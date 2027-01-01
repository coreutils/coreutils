#!/bin/sh
# Test delimiters matching fewer bytes than the delimiter specified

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
print_ver_ numfmt printf

tested=0

# With glibc <= 2.44, MB_CUR_MAX is 1 in CP1255, but 0xE9 0xC4 (yod, hiriq)
# is converted to a single character. https://sourceware.org/PR35092
export LC_ALL=yi_US
yod=$(env printf '\351')
delim=$(env printf '\351\304')
if test "$(locale charmap 2>/dev/null)" = CP1255; then

  tested=1

  # Strip the trailing B even when the unit separator is decoded as one
  # character but counted as two bytes by mbslen.
  num_out=$(numfmt --from=si --unit-separator="$delim" \
                   --suffix=B "1${delim}KB") || fail=1
  test "$num_out" = 1000B || fail=1

  # With MB_CUR_MAX==1 we'll skip, otherwise ensure we process correctly.
  if numfmt --debug -d "$delim" </dev/null 2>err; then
    num_out=$(numfmt --from=si --field=2 -d "$delim" "1${delim}2K")
    test "$num_out" = "1${delim}2000" || fail=1

    # The first byte alone is not the delimiter.
    # Previously numfmt would process memory beyond the trailing yod.
    num_out=$(numfmt --field=2 -d "$delim" "1$yod" "2$yod")
    test "$num_out" = "$(printf '%s\n' "1$yod" "2$yod")" || fail=1
    num_out=$(numfmt --from=si --field=2 -d "$delim" "${yod}x${delim}2K")
    test "$num_out" = "${yod}x${delim}2000" || fail=1
  else
    grep 'failed to set locale' err && warn_ 'yi_US.CP1255 reverted to C'
  fi
fi

# U+FF0C (fullwidth comma) has two encodings in EUC-TW.
export LC_ALL=zh_TW.euctw
short=$(env printf '\241\242')
long=$(env printf '\216\241\241\242')
if test "$(locale charmap 2>/dev/null)" = EUC-TW \
   && numfmt -d "$long" </dev/null; then
  tested=1
  for delim in "$short" "$long"; do
    alias=$short
    test "$delim" = "$short" && alias=$long
    # Keep the alias in field 1 and split at the exact delimiter, if present.
    prefix="a${alias}bc"
    numfmt --from=si --field=2 -d "$delim" \
      "${prefix}${delim}2K" "${prefix}2K" >out || fail=1
    printf '%s\n' "${prefix}${delim}2000" "${prefix}2K" >exp \
      || framework_failure_
    compare exp out || fail=1
  done
fi

test "$tested" = 1 || skip_ 'CP1255 and EUC-TW not supported'

Exit $fail
