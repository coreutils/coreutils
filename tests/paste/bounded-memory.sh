#!/bin/sh
# Ensure that paste -s uses bounded memory.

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
print_ver_ paste

vm=$(get_min_ulimit_v_ timeout 10 paste -s /dev/null) ||
  skip_ 'failed to determine memory limit'

# With -s all lines of a file are joined into one output line,
# which must not be held in memory in its entirety.
for opts in '-s' '-s -d,' '-s -z'; do
  (ulimit -v $(($vm+6000)) \
    && timeout 0.5 paste $opts </dev/zero >/dev/null 2>err)
  ret=$?
  test $ret = 124 || {
    fail=1
    cat err
    echo "paste $opts used too much memory" >&2
  }
done

Exit $fail
