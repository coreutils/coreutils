#!/bin/sh
# Test mv --exchange.

# Copyright 2024-2026 Free Software Foundation, Inc.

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
print_ver_ mv
getlimits_


# Test exchanging files.
touch a || framework_failure_
mkdir b || framework_failure_
if ! mv -T --exchange a b 2>exchange_err; then
  grep "$ENOTSUP" exchange_err || { cat exchange_err; fail=1; }
else
  test -d a || fail=1
  test -f b || fail=1
fi

# Test wrong number of arguments.
touch c || framework_failure_
returns_ 1 mv --exchange a 2>/dev/null || fail=1
returns_ 1 mv --exchange a b c 2>/dev/null || fail=1

# Both files must exist.  Check the behavior with a missing destination.
echo "mv: cannot exchange 'b' and 'd': $ENOENT" >exp-err || framework_failure_
returns_ 1 mv --exchange b d >out 2>err || fail=1
compare /dev/null out || fail=1
compare exp-err err || fail=1

# Check the behavior with a missing source.
echo "mv: cannot stat 'd': $ENOENT" >exp-err || framework_failure_
returns_ 1 mv --exchange d b >out 2>err || fail=1
compare /dev/null out || fail=1
compare exp-err err || fail=1

# Test the behavior with a missing destination in a target directory.
mkdir d || framework_failure_
echo "mv: cannot exchange 'b' and 'd/b': $ENOENT" >exp-err || framework_failure_
for opt in '' --target-directory=; do
  returns_ 1 mv --exchange b ${opt}d >out 2>err || fail=1
  compare /dev/null out || fail=1
  compare exp-err err || fail=1
done

# The remaining tests need a working exchange.
rm -rf a b c d || framework_failure_
touch a b || framework_failure_
mv --exchange a b 2>/dev/null || Exit $fail

# Set the contents of files A and B.
set_ab () { echo "$1" > a && echo "$2" > b || framework_failure_; }
# Check the contents of files A and B.
check_ab () { test "$(cat a)" = "$1" && test "$(cat b)" = "$2"; }

# -i declines or accepts the exchange.
set_ab A B
echo n | mv --exchange -i a b 2>err || fail=1
check_ab A B || fail=1
printf "mv: overwrite 'b'? " >exp-err || framework_failure_
compare exp-err err || fail=1
echo y | mv --exchange -i a b 2>err || fail=1
check_ab B A || fail=1
compare exp-err err || fail=1

# -n and --update=none do not exchange.
for opt in -n --update=none; do
  set_ab A B
  mv --exchange $opt a b >out 2>err || fail=1
  check_ab A B || fail=1
  compare /dev/null out || fail=1
  compare /dev/null err || fail=1
done

# --update exchanges only when the destination is older.
set_ab A B
touch -d '2000-01-01' a && touch -d '2001-01-01' b || framework_failure_
mv --exchange --update a b || fail=1
check_ab A B || fail=1
touch -d '1999-01-01' b || framework_failure_
mv --exchange --update a b || fail=1
check_ab B A || fail=1

# Backups cannot be combined with --exchange.
for opt in -b --backup=none '-S .bak'; do
  set_ab A B
  returns_ 1 mv --exchange $opt a b 2>/dev/null || fail=1
  check_ab A B || fail=1
done

# -T rejects a third operand.
mkdir d || framework_failure_
set_ab A B
returns_ 1 mv --exchange -T a b d 2>err || fail=1
grep "^mv: extra operand 'd'" err || { cat err; fail=1; }
check_ab A B || fail=1

# Exchange several sources with entries in a target directory.
echo C > c && echo dA > d/a && echo dB > d/b && echo dC > d/c \
  || framework_failure_
printf 'n\ny\n' | mv --exchange -i -t d a b 2>err || fail=1
check_ab A dB || fail=1
test "$(cat d/a)" = dA && test "$(cat d/b)" = B || fail=1
mv --exchange -t d a c || fail=1
check_ab dA dB || fail=1
test "$(cat c)" = dC && test "$(cat d/a)" = A && test "$(cat d/c)" = C \
  || fail=1

# A single source is exchanged with the same name in a directory target.
echo notes > d/notes || framework_failure_
mv --exchange a d/ || fail=1
test "$(cat a)" = A && test "$(cat d/a)" = dA || fail=1
test "$(cat d/notes)" = notes || fail=1

Exit $fail
