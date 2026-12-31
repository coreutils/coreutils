#!/bin/sh
# Make sure cp --link -f works when the target exists.
# This failed for 4.0z (due to a bug introduced in that test release).

# Copyright (C) 2000-2026 Free Software Foundation, Inc.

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

touch src || framework_failure_
touch dest || framework_failure_
touch dest2 || framework_failure_


cp -f --link src dest || fail=1
cp -f --symbolic-link src dest2 || fail=1

# --link and --symbolic-link are mutually exclusive.
returns_ 1 cp -s -l src new 2> err || fail=1
test -e new && fail=1
returns_ 1 cp --link --symbolic-link src new 2> err || fail=1
test -e new && fail=1

# --remove-destination reports the removal of a symlink destination,
# whether it points to the source or to another file.
echo src > src && echo other > other || framework_failure_
printf "removed 'dl'\n'src' -> 'dl'\n" > exp || framework_failure_
for target in src other; do
  rm -f dl && ln -s $target dl || framework_failure_
  cp --link --remove-destination --verbose src dl > out || fail=1
  compare exp out || fail=1
  test -L dl && fail=1
  test "$(cat dl)" = src || fail=1
  test "$(cat other)" = other || fail=1
done

# Diagnostics name the full destination file within a target directory.
getlimits_
mkdir s d && echo a > s/n && echo b > d/n || framework_failure_
returns_ 1 cp -l s/n d 2>err || fail=1
echo "cp: cannot create hard link 'd/n' to 's/n': $EEXIST" > exp ||
  framework_failure_
compare exp err || fail=1
returns_ 1 cp -s "$PWD/s/n" d 2>err || fail=1
echo "cp: cannot create symbolic link 'd/n' to '$PWD/s/n': $EEXIST" > exp ||
  framework_failure_
compare exp err || fail=1

Exit $fail
