#!/bin/sh
# Ensure --userspec=UID doesn't set the groups of an unrelated user,
# when UID is only known outside the chroot.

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
print_ver_ chroot

require_root_
require_strace_ setgroups

grep '^#define HAVE_SETGROUPS 1' "$CONFIG_HEADER" >/dev/null \
  || skip_ 'no setgroups support'

# Avoid "nobody", which NSS modules may also provide within the chroot.
uid=1
name=$(id -nu $uid) || skip_ "no user with ID $uid"
gid=$(id -g $uid) || framework_failure_

in_uid=54321  # The ID of NAME within the chroot.
in_gid=54322  # A group that NAME is a member of within the chroot.

mkdir -p newroot/etc || framework_failure_
chmod a+x newroot || framework_failure_  # Allow /true lookup after setuid.
echo "ingroup:x:$in_gid:$name" > newroot/etc/group || framework_failure_

# Trace the groups set for the specified user.
# Note there is no command within the chroot to run.
chroot_groups()
{
  returns_ 127 strace -o trace chroot --userspec="$1" newroot /true
}

# UID is unknown within the chroot, whether or not NAME is a user there.
for in_name in "$name" "not$name"; do
  echo "$in_name:x:$in_uid:$in_uid::/:/bin/sh" > newroot/etc/passwd \
    || framework_failure_

  if test "$in_name" = "$name"; then
    # Skip unless account lookups inside newroot find our user and group.
    chroot_groups "$name" &&
      grep "^setuid[0-9]*($in_uid)" trace &&
      grep "^setgroups.*[^0-9]$in_gid[^0-9]" trace ||
      skip_ 'cannot establish the test user and group inside the chroot'
  fi

  for spec in +$uid $uid +$uid:+$gid $uid:$gid; do
    chroot_groups "$spec" || fail=1
    grep '^setgroups[0-9]*(0,' trace || fail=1
  done
done

Exit $fail
