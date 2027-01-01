#!/bin/sh
# Test an invocation that would infinite loop due to a missing
# overflow check in mulredc2.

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
print_ver_ factor


printf '%s: %s %s\n' 146077762747232966952776282887314548659 37853 \
  3859080198325970648370704643946703 >exp || framework_failure_
timeout 10 factor 146077762747232966952776282887314548659 >err >out || fail=1
compare exp out || fail=1
compare /dev/null err || fail=1

Exit $fail
