#!/bin/sh
# exercise du's --max-depth=N option

# Copyright (C) 2010-2026 Free Software Foundation, Inc.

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
print_ver_ du

mkdir -p a/b/c/d/e || framework_failure_
printf 'a/b/c\na/b\na\n' > exp || framework_failure_

du --max-depth=2 a > out 2>err || fail=1

# Remove the sizes.  They vary between file systems.
cut -f2- out > k && mv k out
compare exp out || fail=1
compare /dev/null err || fail=1

# Repeat, but use -d 1.
printf 'a/b\na\n' > exp || framework_failure_
du -d 1 a > out 2>err || fail=1
cut -f2- out > k && mv k out
compare exp out || fail=1
compare /dev/null err || fail=1

# Repeat, but use -d -1 and check for an error.
# coreutils 9.4 to 9.11 would mistakenly behave as if --max-depth=0 were
# specified when given a negative value.
cat <<\EOF >exp || framework_failure_
du: invalid maximum depth '-1'
Try 'du --help' for more information.
EOF
returns_ 1 du -d -1 a >out 2>err || fail=1
compare /dev/null out || fail=1
compare exp err || fail=1

# -s with a depth of 0 only warns; any other depth conflicts.
printf 'a\n' > exp || framework_failure_
echo 'du: warning: summarizing is the same as using --max-depth=0' > exp-err \
  || framework_failure_
for opts in '-s --max-depth=0' '-d 0 -s'; do
  du $opts a > out 2>err || fail=1
  cut -f2- out > k && mv k out || framework_failure_
  compare exp out || fail=1
  compare exp-err err || fail=1
done
returns_ 1 du -s --max-depth=1 a >out 2>err || fail=1
compare /dev/null out || fail=1
head -n1 err > k && mv k err || framework_failure_
echo 'du: warning: summarizing conflicts with --max-depth=1' > exp-err \
  || framework_failure_
compare exp-err err || fail=1

# The depth is read as a C integer, with the base taken from its prefix.
for depth in 2 02 0x2 +0x2 ' 2'; do
  du -d "$depth" a > out 2>err || fail=1
  printf 'a/b/c\na/b\na\n' > exp || framework_failure_
  cut -f2- out > k && mv k out || framework_failure_
  compare exp out || fail=1
  compare /dev/null err || fail=1
done
for depth in 0 -0 00; do
  du -d "$depth" a > out 2>err || fail=1
  printf 'a\n' > exp || framework_failure_
  cut -f2- out > k && mv k out || framework_failure_
  compare exp out || fail=1
  compare /dev/null err || fail=1
done
for depth in 08 0x '2 ' '+ 2' -0x1 9223372036854775808; do
  returns_ 1 du -d "$depth" a >out 2>err || fail=1
  compare /dev/null out || fail=1
  head -n1 err > k && mv k err || framework_failure_
  echo "du: invalid maximum depth '$depth'" > exp-err || framework_failure_
  compare exp-err err || fail=1
done

Exit $fail
