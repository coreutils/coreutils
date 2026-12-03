#!/bin/sh
# test dir/vdir

# Copyright (C) 2016-2026 Free Software Foundation, Inc.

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
print_ver_ dir vdir

# Unlike ls, dir and vdir default to escape quoting even off a tty.
name=$(printf 'a\033b\nc')
touch "$name" || skip_ 'cannot create a file name containing ESC and newline'

printf '%s\n' 'a\033b\nc' > exp || framework_failure_
dir --color=never "$name" > out || fail=1
compare exp out || fail=1
vdir --color=never --time-style=+T "$name" > out || fail=1
sed 's/^.* T //' out > out.name || framework_failure_
compare exp out.name || fail=1

Exit $fail
