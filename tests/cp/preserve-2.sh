#!/bin/sh
# ensure that cp's --preserve=X,Y option is parsed properly

# Copyright (C) 2002-2026 Free Software Foundation, Inc.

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
print_ver_ cp

# cp -p gives ENOTSUP on NFS on Linux 2.6.9 at least
require_local_dir_

touch f || framework_failure_

cp --preserve=mode,links f g || fail=1

# A non-root user cannot give the copy another owner,
# and that permission failure is silently ignored.
if test "$(id -u)" != 0; then
  for f in /etc/passwd /etc/hosts; do
    test "$(stat -c %u $f 2>/dev/null)" = 0 || continue
    cp -p $f copy > out 2> err || fail=1
    compare /dev/null out || fail=1
    compare /dev/null err || fail=1
    break
  done
fi

Exit $fail
