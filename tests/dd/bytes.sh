#!/bin/sh

# Copyright (C) 2012-2026 Free Software Foundation, Inc.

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
print_ver_ dd true

echo 0123456789abcdefghijklm > in || framework_failure_

# count bytes
for operands in "count=14B" "count=14 iflag=count_bytes"; do
  dd $operands conv=swab < in > out 2> /dev/null || fail=1
  case $(cat out) in
   1032547698badc) ;;
   *) fail=1 ;;
  esac
done

for operands in "iseek=10B" "skip=10 iflag=skip_bytes"; do
  # skip bytes
  dd $operands < in > out 2> /dev/null || fail=1
  case $(cat out) in
   abcdefghijklm) ;;
   *) fail=1 ;;
  esac

  # skip records and bytes from pipe
  echo 0123456789abcdefghijklm |
    dd $operands bs=2 > out 2> /dev/null || fail=1
  case $(cat out) in
   abcdefghijklm) ;;
   *) fail=1 ;;
  esac
done

truncate -s8 expected2
printf '\0\0\0\0\0\0\0\0abcdefghijklm\n' > expected

for operands in "oseek=8B" "seek=8 oflag=seek_bytes"; do
  # seek bytes
  echo abcdefghijklm |
    dd $operands bs=5 > out 2> /dev/null || fail=1
  compare expected out || fail=1

  # Just truncation, no I/O
  dd $operands bs=5 of=out2 count=0 2> /dev/null || fail=1
  compare expected2 out2 || fail=1
done

# Check multiplicative integer parsing
for oseek in '1x2x4 oflag=seek_bytes' '1Bx2x4' '1Bx8' '2Bx4B' '2x4B'; do
  # seek bytes
  echo abcdefghijklm |
    dd oseek=$oseek bs=5 > out 2> /dev/null || fail=1
  compare expected out || fail=1
done

# Check that long multiplier chains don't exhaust a restricted stack.
if (ulimit -S -s 256 && dd if=/dev/null count=1) 2>/dev/null; then
  long_multiplier=$(yes 1x | head -n 10000 | tr -d '\n')1 || framework_failure_
  if env true count="$long_multiplier" if=/dev/null of=/dev/null status=none;
  then
    (ulimit -S -s 256 && touch ulimit-worked &&
      dd count="$long_multiplier" if=/dev/null of=/dev/null status=none) \
        || { test -f ulimit-worked && fail=1; }
  fi
fi

# Negative checks for integer parsing
for count in B B1 Bx1 KBB BB KBb KBx x1 1x 1xx1; do
  returns_ 1 dd count=$count </dev/null >/dev/null || fail=1
done

printf abcdefghijklnopqrstuvwxyz >exp || framework_failure_
for seek_arg in seek=12B 'seek=12 oflag=seek_bytes'; do
  for bs_arg in '' bs=13 obs=13; do
    printf abcdefghijklm >out &&
    printf nopqrstuvwxyz >in || framework_failure_
    dd if=in of=out $bs_arg $seek_arg status=none || fail=1
    compare exp out || fail=1
  done
done

Exit $fail
