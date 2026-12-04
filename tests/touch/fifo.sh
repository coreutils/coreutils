#!/bin/sh
# Make sure touch works on fifos without hanging.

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
print_ver_ touch

mkfifo_or_skip_ fifo


touch fifo || fail=1

echo a >exp-fifo-out || framework_failure_
# Terminate any background process.
cleanup_() { kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; pid=; }
timeout 10 cat fifo >fifo-out & pid=$!
# Try to give the shell some time to open the fifo for reading.
sleep .5
touch fifo >out 2>err || fail=1
timeout 10 sh -c 'cat exp-fifo-out >fifo' || fail=1
wait $pid || fail=1
pid=
compare /dev/null out || fail=1
compare /dev/null err || fail=1
compare exp-fifo-out fifo-out || fail=1

Exit $fail
