#!/bin/sh
# Make sure truncate works on fifos without hanging

# Copyright (C) 2008-2026 Free Software Foundation, Inc.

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
print_ver_ truncate
getlimits_

mkfifo_or_skip_ fifo

# Output FIFO must not hang.
timeout 10 truncate -s0 fifo
test "$?" = 124 && fail=1

# Reference FIFO must not hang either.
touch file || framework_failure_
timeout 10 truncate --reference=fifo file 2>/dev/null
test "$?" = 124 && fail=1

rm -f file &&
echo "truncate: cannot get the size of 'fifo': $ESPIPE" >exp-err &&
echo a >exp-fifo-out || framework_failure_
# Terminate any background process.
cleanup_() { kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; pid=; }
timeout 10 "$SHELL" -c 'cat exp-fifo-out >fifo' & pid=$!
# Try to give the shell some time to open the fifo for writing.
# Note that the test will still pass if it takes longer, but it will
# not be very useful.
sleep .1
returns_ 1 truncate --reference=fifo file >out 2>err || fail=1
timeout 10 cat fifo >fifo-out || fail=1
wait $pid || fail=1
pid=
compare /dev/null out || fail=1
compare exp-err err || fail=1
compare exp-fifo-out fifo-out || fail=1
returns_ 1 test -f fifo || fail=1

Exit $fail
