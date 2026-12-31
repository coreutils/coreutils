#!/bin/sh
# Compare actual numbers from du, assuming block size matches mine.

# Copyright (C) 2003-2026 Free Software Foundation, Inc.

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

mkdir -p a/b d d/sub || framework_failure_

# Ensure that these files contain more than 64 bytes, so that we don't
# immediately disqualify file systems (e.g., NetApp) on which smaller
# files take up zero file system blocks.
printf '%*s' 257 make-sure-the-file-is-non-empty > a/b/F || framework_failure_
printf %4096s x > d/1
cp d/1 d/sub/2

# QUOTING_STYLE does not affect redirected output.
touch 'q name' || framework_failure_
printf '0\tq name\n' > exp || framework_failure_
for style in literal shell-always invalid; do
  QUOTING_STYLE="$style" du -b 'q name' > out 2> err || fail=1
  compare exp out || fail=1
  compare /dev/null err || fail=1
done

# --null disables quoting, and does not inspect QUOTING_STYLE.
QUOTING_STYLE=invalid du -0b 'q name' > out 2> err || fail=1
printf '0\tq name\0' > exp || framework_failure_
compare exp out || fail=1
compare /dev/null err || fail=1


B=$(stat --format=%B a/b/F)

du --block-size=$B -a a > out || fail=1
echo === >> out
du --block-size=$B -a -S a >> out || fail=1
echo === >> out
du --block-size=$B -s a >> out || fail=1

f=$(stat --format=%b a/b/F)
b=$(stat --format=%b a/b)
a=$(stat --format=%b a)
bf=$(expr $b + $f)
tot=$(expr $bf + $a)

cat <<EOF | sed 's/ *#.*//' > exp
$f	a/b/F
$bf	a/b
$tot	a
===
$f	a/b/F   # size of file, a/b/F
$bf	a/b     # size of dir entry, a/b, + size of file, a/b/F
$a	a       # size of dir entry, a
===
$tot	a
EOF

compare exp out || fail=1

# Perform this test only if "." is on a local file system.
# Otherwise, it would fail e.g., on an NFS-mounted Solaris ZFS file system.
# Also skip local ZFS as that was seen to fail intermittently
# (perhaps due to async compression affecting allocations)
if is_local_dir_ . && ! df -T -t zfs .; then
  rm -f out exp
  du --block-size=$B -a d | sort -r -k2,2 > out || fail=1
  echo === >> out
  du --block-size=$B -S d | sort -r -k2,2 >> out || fail=1

  t2=$(stat --format=%b d/sub/2)
  ts=$(stat --format=%b d/sub)
  t1=$(stat --format=%b d/1)
  td=$(stat --format=%b d)
  tot=$(expr $t1 + $t2 + $ts + $td)
  d1=$(expr $td + $t1)
  s2=$(expr $ts + $t2)

  cat <<EOF | sed 's/ *#.*//' > exp
$t2	d/sub/2
$s2	d/sub
$t1	d/1
$tot	d
===
$s2	d/sub
$d1	d           # d + d/1; don't count the dir. entry for d/sub
EOF

  compare exp out || fail=1
fi

# With --separate-dirs, the grand total still includes subdirectories,
# and the block size is applied to the summed bytes.
mkdir -p s/sub || framework_failure_
printf aa > s/f && printf bb > s/sub/f || framework_failure_
du -b -S -c s > out || fail=1
printf '2\ts/sub\n2\ts\n4\ttotal\n' > exp || framework_failure_
compare exp out || fail=1
du -b -S -a -c -d 0 s > out || fail=1
printf '2\ts\n4\ttotal\n' > exp || framework_failure_
compare exp out || fail=1
du --apparent-size -B 3 -S -c s > out || fail=1
printf '1\ts/sub\n1\ts\n2\ttotal\n' > exp || framework_failure_
compare exp out || fail=1

# With --time, the total line shows the newest time.
TZ=UTC0 touch -d '2020-01-01 00:00' s/f s/sub s || framework_failure_
TZ=UTC0 touch -d '2024-03-01 18:00' s/sub/f || framework_failure_
TZ=UTC0 du -b --time -S -c -d 0 s > out || fail=1
printf '2\t2020-01-01 00:00\ts\n4\t2024-03-01 18:00\ttotal\n' > exp \
  || framework_failure_
compare exp out || fail=1

Exit $fail
