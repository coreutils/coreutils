#!/bin/sh
# Ensure the destination is never more accessible than requested.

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
print_ver_ ginstall

require_no_default_acl_ .
umask 022
mkfifo_or_skip_ fifo

# Terminate any background install process
cleanup_() { kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; pid=; }

# Install a fifo's contents.  That way, we can examine the
# destination permissions before they're finalized.
timeout 60 ginstall -m 600 fifo dest & pid=$!

(
  # Now 'install' is reading the fifo.  Wait for the destination file to
  # be written to, encouraging things along by echoing to the fifo.
  while test ! -s dest; do
    echo foo
  done

  stat -c %a dest > mode

  # Close the fifo so that "install" can continue.  But output first,
  # before exiting, otherwise some shells would optimize away the file
  # descriptor that holds the fifo open.
  echo foo
) >fifo || fail=1

# Before coreutils 8.21, this was 644.
# https://bugs.debian.org/598018
echo 600 > exp || framework_failure_
compare exp mode || fail=1

wait $pid || fail=1
test "$(stat -c %a dest)" = 600 || fail=1

Exit $fail
