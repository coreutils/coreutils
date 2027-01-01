#!/bin/sh
# test --group-directories-first

# Copyright (C) 2018-2027 Free Software Foundation, Inc.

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
print_ver_ ls

# Isolate output files from directory being listed
mkdir dir dir/b || framework_failure_
touch dir/a || framework_failure_
ln -s b dir/bl || framework_failure_

ls --group dir > out || fail=1
cat <<\EOF > exp
b
bl
a
EOF
compare exp out || fail=1

ls --group -d dir/* > out || fail=1
cat <<\EOF > exp
dir/b
dir/bl
dir/a
EOF
compare exp out || fail=1

# Ensure entries within each group remain alphabetically sorted, and
# that equal-size files keep a deterministic (by-name) order when
# combined with --sort=size.
mkdir dir2 dir2/dir_b dir2/dir_a dir2/dir_c || framework_failure_
touch dir2/file_c dir2/file_a dir2/file_b || framework_failure_

ls --group-directories-first dir2 > out || fail=1
cat <<\EOF > exp
dir_a
dir_b
dir_c
file_a
file_b
file_c
EOF
compare exp out || fail=1

ls --group-directories-first --sort=size dir2 > out || fail=1
compare exp out || fail=1

# Reverse the order within each group, keeping directories first.
ls --group-directories-first -rv dir2 > out || fail=1
cat <<\EOF > exp
dir_c
dir_b
dir_a
file_c
file_b
file_a
EOF
compare exp out || fail=1

# Without sorting, leave interleaved command line arguments in input order.
set -- dir/a dir/bl dir/b
printf '%s\n' "$@" > exp || framework_failure_
ls --group-directories-first -dU "$@" > out || fail=1
compare exp out || fail=1

Exit $fail
