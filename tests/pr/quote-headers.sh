#!/bin/sh
# Ensure pr quotes file names appropriately in headers
# Before coreutils 9.13 'pr ...' would not quote problematic file names.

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
print_ver_ pr printf

NL='
'

# Check that a file name with newlines is quoted.
name=$(env printf a"$NL"b) &&
qname=$(env printf '%q' "$name") &&
env printf 'x\n' >"$name" &&
env printf '\n\n%s\n\n\nx\n\n\n\n\n\n' "D      $qname      Page 1" >exp \
  || framework_failure_
pr -l11 -w30 --date-format=D "$name" >out 2>err || fail=1
compare exp out || fail=1
compare /dev/null err || fail=1

# Check that a file name without special characters is not quoted.
env printf 'x\n' >a.b &&
env printf '\n\n%s\n\n\nx\n\n\n\n\n\n' 'D     a.b     Page 1' >exp \
  || framework_failure_
pr -l11 -w20 --date-format=D a.b >out 2>err || fail=1
compare exp out || fail=1
compare /dev/null err || fail=1

# Check that a header given by -h is not quoted.
header=$(env printf a"$NL"b) &&
env printf 'x\n' >inp &&
env printf '\n\n%s\n\n\nx\n\n\n\n\n\n' "D     $header      Page 1" >exp \
  || framework_failure_
pr -l11 -w20 --date-format=D -h "$header" inp >out 2>err || fail=1
compare exp out || fail=1
compare /dev/null err || fail=1

Exit $fail
