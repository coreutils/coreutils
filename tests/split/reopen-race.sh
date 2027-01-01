#!/bin/sh
# Test 'split -n r/N' when an output file is replaced or disappears.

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
print_ver_ split
getlimits_

# Some systems accept 'ulimit -n' but ignore the limit.
(ulimit -n 20) || skip_ 'cannot modify open file descriptor limit'
(ulimit -n 0 && cat /dev/null) 2>/dev/null &&
  skip_ 'open file descriptor limit not enforced'

echo a >exp-a &&
cp exp-a target &&
echo "split: 'xaa' was replaced while writing; aborting" >exp-target &&
echo "split: xaa: $ENOENT" >exp-missing || framework_failure_

# Supply just one line until split has opened xaa.  With the descriptor
# limit below, split must reopen xaa by the third round.
opened_() { sleep "$1"; test -f xaa; }
for dest in target missing; do
  {
    echo 1 &&
    retry_delay_ opened_ .01 10 &&
    ln -sf "$dest" xaa &&
    seq 2 61
  } | (ulimit -n 20 && returns_ 1 split -n r/30 2>err) || fail=1
  compare exp-$dest err || fail=1
  rm xaa || framework_failure_
done

# Make sure the target remains unchanged.
compare exp-a target || fail=1

Exit $fail
