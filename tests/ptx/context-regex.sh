#!/bin/sh
# Ensure a context separator matching at the start of a context is accepted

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
print_ver_ ptx

# coreutils-8.29 through 9.12 treated a separator matching at the start of
# the remaining text as a match of length zero, and exited with a bogus
# "regular expression has a match of length zero" diagnostic.

printf 'a\nb\n' > plain.in || framework_failure_
printf 'a\n\nb\n' > blank.in || framework_failure_
ptx -G plain.in > exp 2> err || fail=1
compare /dev/null err || fail=1
ptx -G blank.in > out 2> err || fail=1
compare /dev/null err || fail=1
compare exp out || fail=1

# Likewise for the default end of sentence separator, with a line
# holding just a period.
printf 'x.\n.\ny\n' > dot.in || framework_failure_
ptx dot.in > out 2> err || fail=1
compare /dev/null err || fail=1

Exit $fail
