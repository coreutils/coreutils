#!/bin/sh
# Ensure id and groups list a group ID only once, even when several
# supplementary groups map to the same overflow ID in a user namespace.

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
print_ver_ id groups
skip_if_root_

test 2 -le $(id -G | wc -w) || skip_ 'requires at least two groups'
unshare -U unshare --version || skip_ 'unshare -U is unavailable'
overflow_gid=$(cat /proc/sys/kernel/overflowgid) ||
  skip_ 'overflow gid is unavailable'

unshare -U id -G > out || fail=1
echo "$overflow_gid" > exp || framework_failure_
compare exp out || fail=1

unshare -U groups > out || fail=1
test $(wc -w < out) = 1 || fail=1

unshare -U id > out || fail=1
sed 's/.* groups=//' out > groups || framework_failure_
case $(cat groups) in *,*) fail=1;; esac

Exit $fail
