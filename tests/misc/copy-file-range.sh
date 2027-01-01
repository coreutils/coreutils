#!/bin/sh
# Check write error diagnostics from copy_file_range.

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
print_ver_ cat cp
require_strace_ copy_file_range
getlimits_

# Force cp past FICLONE even on file systems that support reflinks.
fail_copy ()
{
  strace -o trace -e inject=ioctl:error=EOPNOTSUPP \
    -e inject=copy_file_range:error=$errnum:when=1 "$@"
}

# Make the first input large enough for cat to use copy_file_range.
seq 2000 >in && echo next >next || framework_failure_

for errnum in ENOSPC EDQUOT EROFS EIO; do
  eval msg=\$$errnum
  if test "$errnum" = EIO; then
    # EIO can also indicate a read error.  cat should try the next file.
    echo "cat: error copying 'in' to standard output: $msg" >exp-cat ||
      framework_failure_
    echo "cp: error copying 'in' to 'dst': $msg" >exp-cp || framework_failure_
    expected=next
  else
    echo "cat: write error: $msg" >exp-cat || framework_failure_
    echo "cp: error writing 'dst': $msg" >exp-cp || framework_failure_
    expected=/dev/null
  fi

  returns_ 1 fail_copy cat in next >out 2>err || fail=1
  grep 'copy_file_range.*(INJECTED)' trace >/dev/null 2>&1 ||
    skip_ 'cannot intercept copy_file_range in cat'
  compare exp-cat err || fail=1
  compare "$expected" out || fail=1

  returns_ 1 fail_copy cp in dst 2>err || fail=1
  grep 'copy_file_range.*(INJECTED)' trace >/dev/null 2>&1 ||
    skip_ 'cannot intercept copy_file_range in cp'
  compare exp-cp err || fail=1
done

Exit $fail
