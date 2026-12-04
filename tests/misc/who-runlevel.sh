#!/bin/sh
# Test run-level decoding from ordinary utmpx records.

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

. "${srcdir=.}/tests/init.sh"; path_prepend_ ./src ./tests
print_ver_ who
require_built_ who

status=0
who-runlevel-fixture firstx 3 S || status=$?
case $status in
  0) ;;
  77) skip_ 'utmpx run-level records are not supported';;
  *) framework_failure_ 'failed to write utmpx records';;
esac

who-runlevel-fixture secondx 5 3 || framework_failure_
who --runlevel firstx >out || fail=1
who --runlevel secondx >>out || fail=1
# Ignore the formatted timestamp but check both run levels and predecessors.
awk '{print $1, $2, $NF}' out >levels || framework_failure_
printf '%s\n' 'run-level 3 last=S' 'run-level 5 last=3' >exp \
  || framework_failure_
compare exp levels || fail=1
Exit $fail
