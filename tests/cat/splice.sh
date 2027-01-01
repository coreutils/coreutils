#!/bin/sh
# Test some cases where 'cat' uses the splice system call.

# Copyright (C) 2026-2027 Free Software Foundation, Inc.

# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.

# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.

# You should have received a copy of the GNU General Public License
# along with this program.  If not, see <https://www.gnu.org/licenses/>.

. "${srcdir=.}/tests/init.sh"; path_prepend_ ./src
print_ver_ cat
getlimits_
uses_strace_

# Check the non pipe output case, since that is different with splice
if timeout 10 true; then
  timeout .1 cat /dev/zero >/dev/null
  test $? = 124 || fail=1
fi

# Ensure we fallback to write() if there is an issue with (async) zero-copy
zc_syscalls='io_uring_setup io_uring_enter io_uring_register memfd_create
             sendfile splice tee vmsplice'
syscalls=$(
  for s in $zc_syscalls; do
    strace -qe trace="$s" true >/dev/null 2>&1 && echo "$s"
  done | paste -s -d,)

no_zero_copy() {
  strace -f -o /dev/null -e inject=${syscalls}:error=ENOSYS "$@"
}
if no_zero_copy true; then
  test "$(no_zero_copy cat /dev/zero | head -c 2 | tr '\0' 'y')" = 'yy' \
    || fail=1
fi
# Ensure we fallback to write() if there is an issue with pipe2()
# For example if we don't have enough file descriptors available.
no_pipe() { strace -f -o /dev/null -e inject=pipe,pipe2:error=EMFILE "$@"; }
if no_pipe true; then
  no_pipe timeout .1 cat /dev/zero >/dev/null
  test $? = 124 || fail=1
fi

# Demonstrate that splice() doesn't support concurrent readers.
# This is not a supported/practical use case for cat as one can't have
# any defined record delimiting with concurrent readers.
truncate -s 1M in
reader() { cat "$@" <&3 >&4; }
{ reader | reader -; } 3<in 4>&1 | wc -c >out
test "$(wc -c <in)" -eq "$(cat out)" ||
  { echo 'expected splice() shared read pos failure' >&2; }

# Demonstrate that copy_file_range() doesn't support concurrent writers.
# This is not a supported/practical use case for cat as one can't have
# any defined ordering in the output with concurrent writers.
truncate -s12345 f1 f2 f3 f4
echo f1 f2 f3 f4 | xargs -P4 -n1 cat >combined
test $(stat -c %s combined) -eq $((12345*4)) ||
  { echo 'expected copy_file_range() shared write pos failure' >&2; }

# When cat and the shell share an output offset, neither should
# overwrite the other's data.  The order of the writes can vary.
(
  set +x  # Keep shell tracing out of the log.
  exec >log 2>&1
  for i in $(seq 2000); do
    echo out
    echo err >&2
  done | ${EXAMPLE_FILTER_WITH_FALLBACK_TO:-cat}
) || fail=1
test "$(wc -l <log)" -eq 4000 || fail=1

Exit $fail
