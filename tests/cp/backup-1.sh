#!/bin/sh
# Test cp backup.

# Copyright (C) 1997-2026 Free Software Foundation, Inc.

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

suffix=.b
file=F
file_backup="$file$suffix"

echo test > $file || framework_failure_

# Specify both version control and suffix so the environment variables
# (possibly set by the user running these tests) aren't used.
cp --force --backup=simple --suffix=$suffix $file $file || fail=1
cp -T --force --backup=simple --suffix=$suffix $file $file || fail=1

test -f $file || fail=1
test -f $file_backup || fail=1
compare $file $file_backup > /dev/null || fail=1

# A bare --backup keeps the method given by an earlier --backup=METHOD.
echo a > a && echo b > b || framework_failure_
cp --backup=numbered --backup a b || fail=1
test "$(cat b.~1~)" = b || fail=1
test -f b~ && fail=1
rm -f b.~1~ && echo b > b || framework_failure_
cp --backup=none --backup a b || fail=1
test -f b~ && fail=1
test -f b.~1~ && fail=1

# An empty VERSION_CONTROL is treated as unset, so -b makes a simple backup.
rm -f a b b~ && echo a > a && echo b > b || framework_failure_
VERSION_CONTROL= cp -b a b || fail=1
test "$(cat b)" = a || fail=1
test "$(cat b~)" = b || fail=1

# Verbose output names the backup.
for opts in '-vb' '-v --backup=numbered' '-vb -S .bak' '-v --backup=off'; do
  rm -f a b b~ b.~*~ b.bak && echo a > a && echo b > b || framework_failure_
  cp $opts a b > out || fail=1
  case $opts in
    *-S*) backup=" (backup: 'b.bak')" ;;
    *numbered) backup=" (backup: 'b.~1~')" ;;
    *off) backup= ;;
    *) backup=" (backup: 'b~')" ;;
  esac
  echo "'a' -> 'b'$backup" > exp || framework_failure_
  compare exp out || fail=1
done

Exit $fail
