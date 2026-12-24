#!/bin/sh
# Ensure df does not split -t or -x arguments on commas.

# Copyright (C) 2026 Free Software Foundation, Inc.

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
print_ver_ df

# The same type both selected and excluded is diagnosed.
echo "df: file system type 'foo' both selected and excluded" > exp ||
  framework_failure_
returns_ 1 df -t foo -x foo > out 2> err || fail=1
compare /dev/null out || fail=1
compare exp err || fail=1

# "bar,foo" is a single type name, distinct from "foo".
for opts in '-t foo -x bar,foo' '-t bar,foo -x foo'; do
  df $opts > out 2> err
  grep 'both selected and excluded' err && fail=1
done

Exit $fail
