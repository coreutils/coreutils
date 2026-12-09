#!/bin/sh
# Ensure that cp -b handles directories appropriately

# Copyright (C) 2006-2026 Free Software Foundation, Inc.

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
print_ver_ cp ginstall

mkdir x y || framework_failure_


cp -a x y || fail=1

# This would mistakenly create a backup of y/x (y/x~) in coreutils-6.3.
cp -ab x y || fail=1
test -d y/x || fail=1
test -d y/x~ && fail=1

# Bug 62607.
# This would fail to backup using rename, and thus fail to replace the file
mkdir -p src/foo dst/foo || framework_failure_
touch src/foo/bar dst/foo/bar || framework_failure_
cp --recursive --backup src/* dst || fail=1

# cp -b and install -b do not back up a directory, so they must refuse to
# copy a non-directory onto one, as they do without -b.  coreutils 9.5 to
# 9.12 would instead open the destination for writing, and so would write
# through a symlink replacing that directory in the meantime.
touch f || framework_failure_
mkdir d e e/f || framework_failure_
cat <<\EOF > exp || framework_failure_
cp: cannot overwrite directory 'd' with non-directory 'f'
EOF
for opt in -b --backup=numbered '-b --remove-destination'; do
  returns_ 1 cp $opt -T f d 2>err || fail=1
  compare exp err || fail=1
  test -d d || fail=1
done
cat <<\EOF > exp || framework_failure_
ginstall: cannot overwrite directory 'e/f' with non-directory 'f'
EOF
for opt in -b --backup=numbered; do
  returns_ 1 ginstall $opt f e 2>err || fail=1
  compare exp err || fail=1
  test -d e/f || fail=1
done

# Likewise the destination is not backed up when the source is "DIR/.",
# in which case coreutils 9.5 to 9.12 would remove a non-directory
# destination without backing it up.
echo data > file || framework_failure_
cat <<\EOF > exp || framework_failure_
cp: cannot overwrite non-directory 'file' with directory 'd/.'
EOF
returns_ 1 cp -ab d/. file 2>err || fail=1
compare exp err || fail=1
test -f file || fail=1

# A non-directory destination is still backed up and then replaced.
cp -ab d file || fail=1
test -d file || fail=1
test -f file~ || fail=1

Exit $fail
