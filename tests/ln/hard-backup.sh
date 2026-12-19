#!/bin/sh
# Ensure that 'ln --backup F F' gives a proper diagnostic.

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
print_ver_ ln

touch f || framework_failure_


ln --backup f f 2> out && fail=1
cat <<\EOF > exp || framework_failure_
ln: 'f' and 'f' are the same file
EOF

compare exp out || fail=1

# A symlink hard-linked onto itself is the same file,
# even when it dangles or is named differently.
ln -s f link && ln -s missing dangling || framework_failure_
for args in '-f link link' '-f link ./link' '-f -t . link' '-fT link link' \
            '-fP link link' '-f dangling dangling'; do
  returns_ 1 ln $args 2>err || fail=1
  grep -F 'are the same file' err || { cat err; fail=1; }
done
test "$(readlink link)" = f || fail=1
test "$(readlink dangling)" = missing || fail=1

# With --backup, a symlink to the source is backed up and replaced.
for opt in -b -bf; do
  rm -f link link~ && ln -s f link || framework_failure_
  ln $opt f link || fail=1
  test -L link && fail=1
  test "$(readlink link~)" = f || fail=1
done

Exit $fail
