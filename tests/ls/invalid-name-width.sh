#!/bin/sh
# Ensure names with invalid multi-byte characters output without quoting
# are given a sensible width for column layout and --sort=width.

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
print_ver_ ls

{ test -n "$LOCALE_FR_UTF8" && test "$LOCALE_FR_UTF8" != none; } ||
  skip_ 'French UTF-8 locale not available'
# Measure width in UTF-8, but sort file names containing invalid bytes in C.
unset LC_ALL
export LC_CTYPE="$LOCALE_FR_UTF8" LC_COLLATE=C

bad=$(printf 'c\377longname')
mkdir d || framework_failure_
touch d/a d/b d/d d/e d/f || framework_failure_
touch "d/$bad" || skip_ 'invalid UTF-8 file names not supported'

# Previously the width of $bad wrapped to SIZE_MAX,
# so all names were output on a single line exceeding the width.
ls -N --show-control-chars -C -w 20 -T 0 d > out || fail=1
printf 'a  %s  e\nb  d           f\n' "$bad" > exp || framework_failure_
compare exp out || fail=1

# Previously $bad sorted as the narrowest name.
ls -N --show-control-chars --sort=width d > out || fail=1
printf 'a\nb\nd\ne\nf\n%s\n' "$bad" > exp || framework_failure_
compare exp out || fail=1

Exit $fail
