#!/bin/sh
# Ensure cp rejects more than one target directory.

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
print_ver_ cp

touch a || framework_failure_
mkdir d1 d2 || framework_failure_

echo 'cp: multiple target directories specified' > exp || framework_failure_

for opts in '-t d1 -t d2' '-t d1 -t d1' '--target-directory=d1 -t d2' \
            '-t missing -t d2'; do
  returns_ 1 cp $opts a > out 2> err || fail=1
  compare /dev/null out || fail=1
  compare exp err || fail=1
  test -e d1/a || test -e d2/a && fail=1
done

Exit $fail
