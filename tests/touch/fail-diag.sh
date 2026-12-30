#!/bin/sh
# make sure touch gives reasonable diagnostics

# Copyright (C) 2001-2026 Free Software Foundation, Inc.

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
print_ver_ touch
skip_if_root_

file=/no-such-dir/file

touch $file > out 2>&1 && fail=1
cat <<EOF > exp
touch: cannot touch '$file': No such file or directory
EOF

compare exp out || fail=1

# Invalid dates are diagnosed, even without a file operand.
for args in '-d 2005-43-21 f' '-d zz' '-t zz'; do
  returns_ 1 touch $args > out 2> err || fail=1
  date=$(echo "$args" | cut -d' ' -f2)
  echo "touch: invalid date format '$date'" > exp || framework_failure_
  compare /dev/null out || fail=1
  compare exp err || fail=1
done
test -e f && fail=1

# Likewise for a missing reference file.
returns_ 1 touch -r nope > out 2> err || fail=1
echo "touch: failed to get attributes of 'nope': No such file or directory" \
  > exp || framework_failure_
compare /dev/null out || fail=1
compare exp err || fail=1

Exit $fail
