#!/bin/sh
# Ensure the threads of 'sort' synchronize when passing on merged lines.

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
print_ver_ sort
require_valgrind_

grep '^#define HAVE_PTHREAD_T 1' "$CONFIG_HEADER" > /dev/null ||
  skip_ 'requires pthreads'

# sort uses more than one thread only from 128Ki lines on.
seq 200000 > in || framework_failure_

# Alternate between the threads where supported,
# as otherwise one of them often does all of the merging.
helgrind='valgrind --tool=helgrind --fair-sched=try --error-exitcode=3'

$helgrind sort --parallel=1 /dev/null > /dev/null 2>&1 ||
  skip_ 'requires a working helgrind'

# From 8.8 to 9.12 a thread stored merged lines for the parent node,
# and their new end, without holding the lock of the parent node.
$helgrind sort --parallel=2 in > /dev/null || fail=1

Exit $fail
