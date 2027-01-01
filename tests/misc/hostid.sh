#!/bin/sh
# Validate hostid operation

# Copyright (C) 2026-2027 Free Software Foundation, Inc.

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
print_ver_ hostid

# params required
returns_ 1 hostid --foo || fail=1
returns_ 1 hostid foo || fail=1

# Should always succeed
hostid=$(hostid) || fail=1

# Should always return a value
test -n "$hostid" || fail=1

# Warn about unexpected values
{ test "$hostid" = 0 || test "$hostid" = 4294967296; } &&
  skip_ "Unexpected hostid: $hostid"

Exit $fail
