#!/bin/sh
# Test for races when 'mktemp' removes the file or directory.

# Copyright (C) 2026 Free Software Foundation, Inc.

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
print_ver_ mktemp timeout
require_strace_ 'write,writev'
getlimits_

# Stop after a failed write to standard output, before we remove the
# just-created file or directory.
# No setsid needed as timeout runs strace in a separate process group.
inject=write,writev:error=ENOSPC:signal=SIGSTOP:when=1
timeout -k 1 60 strace --quiet=all -o /dev/null \
  -e fd=1 -e inject=$inject true 2>/dev/null \
  || skip_ 'strace does not support the required injection options'

tracer=
cleanup_()
{
  test ! -s pid || kill -KILL "$(cat pid)" 2>/dev/null
  if test -n "$tracer"; then
    kill "$tracer" 2>/dev/null
    wait "$tracer" 2>/dev/null
  fi
}

stopped_() { sleep "$1"; grep 'stopped by SIGSTOP' trace >/dev/null; }

echo a >exp-a &&
echo "mktemp: write error: $ENOSPC" >exp-err || framework_failure_

for opt in '' --directory; do
  mkdir d1 d2 || framework_failure_

  timeout -k 1 60 strace --quiet=all -o trace -e fd=1 -e inject=$inject \
    $SHELL -c '(echo $$ >pid); exec mktemp '$opt' --tmpdir=d1 tmpXXX' \
    2>err & tracer=$!
  retry_delay_ stopped_ .1 6 || framework_failure_ 'mktemp did not stop'

  # Move the directory containing the file/directory created by 'mktemp',
  # and create a symlink in its place.
  set -- d1/tmp???
  tmp=$(basename $1)
  if test -z "$opt"; then
    cp exp-a d2/"$tmp" || framework_failure_
  else
    mkdir d2/"$tmp" || framework_failure_
  fi
  mv d1 d1.orig && ln -s d2 d1 || framework_failure_

  kill -CONT "$(cat pid)" || framework_failure_
  returns_ 1 wait "$tracer" || fail=1
  tracer=
  rm -f pid || framework_failure_

  # Make sure that 'mktemp' removes the file/directory that it created,
  # instead of the one moved in its place.
  if test -z "$opt"; then
    compare exp-a d2/"$tmp" || fail=1
  else
    test -d d2/"$tmp" || fail=1
  fi
  returns_ 1 test -e d1.orig/"$tmp" || fail=1
  compare exp-err err || fail=1

  rm -rf d1 d1.orig d2 || framework_failure_
done

Exit $fail
