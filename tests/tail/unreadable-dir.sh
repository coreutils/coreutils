#!/bin/sh
# Ensure tail diagnoses an unreadable directory as an open failure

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
print_ver_ tail
skip_if_root_
getlimits_

mkdir dir || framework_failure_
printf 'one\ntwo\n' > next || framework_failure_
chmod 111 dir || framework_failure_

printf '==> next <==\ntwo\n' > exp || framework_failure_
echo "tail: cannot open 'dir' for reading: $EACCES" > experr ||
  framework_failure_
returns_ 1 tail -n1 dir next > out 2> err || fail=1
compare exp out || fail=1
compare experr err || fail=1

Exit $fail
