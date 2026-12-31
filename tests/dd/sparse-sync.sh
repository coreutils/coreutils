#!/bin/sh
# Ensure dd conv=sparse extends the output before syncing it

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
print_ver_ dd
require_strace_ ftruncate

head -c 4096 /dev/zero > in || framework_failure_

for sync in fsync fdatasync; do
  rm -f out || framework_failure_
  strace -o trace -e trace=ftruncate,fsync,fdatasync \
    dd if=in of=out bs=4096 status=none conv=sparse,$sync || fail=1
  test $(stat -c %s out) = 4096 || fail=1
  # The trailing hole must be created before the sync.
  sed -n -e 's/^\(ftruncate\)[0-9]*(.*/\1/p' \
         -e 's/^\(f[a-z]*sync\)(.*/\1/p' trace > calls || fail=1
  printf '%s\n' ftruncate $sync > exp || framework_failure_
  compare exp calls || fail=1
done

Exit $fail
