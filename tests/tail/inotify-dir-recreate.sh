#!/bin/sh
# Makes sure, inotify will switch to polling mode if directory
# of the watched file was removed and recreated.
# (...instead of getting stuck forever)

# Copyright (C) 2017-2026 Free Software Foundation, Inc.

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
require_inotify_supported_

# Terminate any background tail process
cleanup_() { kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; pid=; }

cleanup_fail_ ()
{
  cat out
  fail_ "$1"
}

# $check_re - string to be found
# $check_f - file to be searched
check_tail_output_ ()
{
  local delay="$1"
  sleep $delay
  grep "$check_re" "$check_f" > /dev/null
}

grep_timeout_ ()
{
  check_re="$1"
  check_f="$2"
  retry_delay_ check_tail_output_ .1 7
}

# Prepare the file to be watched
mkdir dir && echo 'inotify' > dir/file || framework_failure_

# Speed up the fallback-to-polling phase.
fastpoll='-s.1 --max-unchanged-stats=1'

# tail can print the file contents before installing its inotify watches.
# Wait for the mode before checking for errors setting up those watches.
timeout 60 tail --debug --pid=$$ -F $fastpoll dir/file >out 2>&1 & pid=$!
grep_timeout_ 'using .* mode' out ||
  cleanup_fail_ 'tail did not report its mode'

inotify_failed_re='inotify (resources exhausted|cannot be used)'
grep -E "$inotify_failed_re" out &&
  skip_ "inotify can't be used"

grep 'using notification mode' out >/dev/null ||
  cleanup_fail_ 'tail did not switch to notification mode'

# Note we separate the unlink() and subsequent rmdir() here
# to avoid tail triggering concurrent dir lookups with its recheck().
# TODO: look into addressing delayed delivery of IN_DELETE_SELF
# when 'rm -r dir' is used.
rm dir/file || framework_failure_
grep_timeout_ 'has become inaccessible' out ||
  cleanup_fail_ 'tail did not notice the file removal'

rmdir dir || framework_failure_
grep_timeout_ 'using polling mode' out ||
  cleanup_fail_ 'tail did not switch to polling mode'

# Recreate the dir, must get a message about recreation
mkdir dir && touch dir/file || framework_failure_
grep_timeout_ 'appeared' out ||
  cleanup_fail_ 'previously removed file did not appear'

# Expected result for the whole process
cat <<\EOF > exp || framework_failure_
inotify
tail: using notification mode
tail: 'dir/file' has become inaccessible: No such file or directory
tail: directory containing watched file was removed
tail: inotify cannot be used, reverting to polling
tail: using polling mode
tail: 'dir/file' has appeared;  following new file
EOF

compare exp out || fail=1

Exit $fail
