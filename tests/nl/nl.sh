#!/bin/sh
# exercise nl functionality

# Copyright (C) 2002-2026 Free Software Foundation, Inc.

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
print_ver_ nl
getlimits_

echo a | nl > out || fail=1
echo b | nl -s%n >> out || fail=1
echo c | nl -n ln >> out || fail=1
echo d | nl -n rn >> out || fail=1
echo e | nl -n rz >> out || fail=1
echo === >> out
printf 'a\n\n' | nl > t || fail=1; cat -A t >> out
cat <<\EOF > exp
     1	a
     1%nb
1     	c
     1	d
000001	e
===
     1^Ia$
       $
EOF
compare exp out || fail=1

# Ensure numbering reset at each delimiter.
# coreutils <= v8.25 only reset at a page header.
printf '%s\n' '\:\:\:' a '\:\:' b '\:' c > in.txt || framework_failure_
nl -ha -fa in.txt > out.tmp || fail=1
nl -p -ha -fa in.txt >> out.tmp || fail=1
sed '/^$/d' < out.tmp > out || framework_failure_
cat <<\EOF > exp
     1	a
     1	b
     1	c
     1	a
     2	b
     3	c
EOF
compare exp out || fail=1

# Ensure we only indicate overflow when needing to output overflowed numbers
returns_ 1 nl -v$INTMAX_OFLOW /dev/null || fail=1
printf '%s\n' a \\:\\: b > in.txt || framework_failure_
nl -v$INTMAX_MAX in.txt > out || fail=1
cat <<EOF > exp
$INTMAX_MAX	a

$INTMAX_MAX	b
EOF
compare exp out || fail=1
returns_ 1 nl -p -v$INTMAX_MAX in.txt > out || fail=1

# Test negative iteration
returns_ 1 nl -i$INTMAX_UFLOW /dev/null || fail=1
printf '%s\n' a b > in.txt || framework_failure_
nl -v$INTMAX_MAX -i$INTMAX_MIN in.txt > out || fail=1
cat <<EOF > exp
$INTMAX_MAX	a
    -1	b
EOF
compare exp out || fail=1
printf '%s\n' a b c > in.txt || framework_failure_
returns_ 1 nl -v$INTMAX_MAX -i$INTMAX_MIN in.txt > out || fail=1

# Test GNU extension to --section-delimiter, of disabling section matching
printf '%s\n' a '\:\:' c > in.txt || framework_failure_
nl -d '' in.txt > out || fail=1
cat <<\EOF > exp
     1	a
     2	\:\:
     3	c
EOF
compare exp out || fail=1

# Test GNU extension to --section-delimiter, of supporting strings longer than 2
printf '%s\n' a foofoo c > in.txt || framework_failure_
nl -d 'foo' in.txt > out || fail=1
cat <<EOF > exp
     1	a

     1	c
EOF
compare exp out || fail=1

# Ensure single char delimiters assume a following ':' character (as per POSIX)
# coreutils <= v8.32 didn't match single char delimiters at all
printf '%s\n' a x:x: c > in.txt || framework_failure_
nl -d 'x' in.txt > out || fail=1
cat <<EOF > exp
     1	a

     1	c
EOF
compare exp out || fail=1

# Ensure a single char delimiter is handled after a longer one.
# coreutils 9.0 to 9.12 wrote the new delimiter through the previous argument.
printf '%s\n' a x:x: c > in.txt || framework_failure_
nl -d foo -d x in.txt > out || fail=1
cat <<EOF > exp
     1	a

     1	c
EOF
compare exp out || fail=1

# Test that all files are processed.
echo a > file1
echo b > file2
returns_ 1 nl file1 missing file2 > out 2> err || fail=1
cat <<EOF > exp-out || framework_failure_
     1	a
     2	b
EOF
cat <<EOF > exp-err || framework_failure_
nl: missing: No such file or directory
EOF
compare exp-out out || fail=1
compare exp-err err || fail=1

printf 'a\n\nb\n\nc' >inp || framework_failure_
nl -d '' inp >out 2>err || fail=1
printf '     1\ta\n       \n     2\tb\n       \n     3\tc\n' >exp \
  || framework_failure_
compare exp out || fail=1
compare /dev/null err || fail=1

# Negative -v and -i values are accepted.
printf 'a\nb\n' > inp || framework_failure_
nl -v -1 inp > out || fail=1
printf '    -1\ta\n     0\tb\n' > exp || framework_failure_
compare exp out || fail=1
nl -v 5 -i -1 inp > out || fail=1
printf '     5\ta\n     4\tb\n' > exp || framework_failure_
compare exp out || fail=1

# Option values may start with a hyphen.
echo a | nl -s -z > out || fail=1
echo a | nl -s -- >> out || fail=1
echo a | nl --number-separator -x >> out || fail=1
printf 'a\n-z\nb\n' | nl -d -z >> out || fail=1
printf 'a\n----\nb\n' | nl -d -- >> out || fail=1
printf '     1-za\n     1--a\n     1-xa\n     1\ta\n\n       b\n' > exp \
  || framework_failure_
printf '     1\ta\n\n     1\tb\n' >> exp || framework_failure_
compare exp out || fail=1
for opt in -b -h -f -n; do
  returns_ 1 nl $opt -x </dev/null 2>err || fail=1
  grep -F -- "'-x'" err || { cat err; fail=1; }
done

# Numeric option values may start with whitespace.
printf 'a\n\n\nb\n' > inp || framework_failure_
nl -w ' 3' inp > out || fail=1
printf '  1\ta\n    \n    \n  2\tb\n' > exp || framework_failure_
compare exp out || fail=1
nl --number-width="$(printf '\t+3')" inp > out || fail=1
compare exp out || fail=1
nl -v ' 2' inp > out || fail=1
printf '     2\ta\n       \n       \n     3\tb\n' > exp || framework_failure_
compare exp out || fail=1
nl -ba -i "$(printf '\f2')" inp > out || fail=1
printf '     1\ta\n     3\t\n     5\t\n     7\tb\n' > exp || framework_failure_
compare exp out || fail=1
nl -ba -l "$(printf '\v2')" inp > out || fail=1
printf '     1\ta\n       \n     2\t\n     3\tb\n' > exp || framework_failure_
compare exp out || fail=1
for w in '3 ' ' -3' ' '; do
  returns_ 1 nl --number-width="$w" </dev/null 2>/dev/null || fail=1
done

# An invalid numbering style is diagnosed even if a valid one follows.
for args in '-bx -ba' '-hx -hn' '-fz -fn'; do
  returns_ 1 nl $args </dev/null >out 2>err || fail=1
  compare /dev/null out || fail=1
  grep -F 'numbering style' err || { cat err; fail=1; }
done
returns_ 1 nl '-bp[' -ba </dev/null >out 2>err || fail=1
compare /dev/null out || fail=1

Exit $fail
