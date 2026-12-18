#!/bin/sh
# Verify that tail works even when it's reading from a file
# that is not at its beginning.  Based on a report from John Roll.

# Copyright (C) 2001-2026 Free Software Foundation, Inc.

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
print_ver_ tail

(echo 1; echo 2) > k || framework_failure_


sh -c 'read x; tail' < k > out || fail=1
cat <<EOF > exp
2
EOF

compare exp out || fail=1

# Ensure the starting offset of a seekable stdin is respected,
# in both the seeking and the streaming implementations,
# and including at or past the original end of file.
yes prefix | head -n100000 > big || framework_failure_
prefix_size=$(stat -c %s big) || framework_failure_
printf 'one\ntwo\n' >> big || framework_failure_
for mode in '' ---presume-input-pipe; do
  for args in '4 -n10 two' '1 -n1 two' '4 -c10 two' '1 -c2 o' \
              '1 -n+2 two' '4 -c+2 wo' '8 -n10' '9 -n10' '9 -c10'; do
    set -- $args
    offset=$(($prefix_size + $1))
    { test $# = 2 || echo "$3"; } > exp || framework_failure_
    { dd bs=1 skip=$offset iflag=skip_bytes count=0 status=none &&
      tail $mode $2; } < big > out || fail=1
    compare exp out || fail=1
  done
done

Exit $fail
