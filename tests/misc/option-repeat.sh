#!/bin/sh
# Ensure a repeated option, or one overridden by a later option,
# behaves as if only the last one were given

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
print_ver_ cp date ln mkdir mktemp mv pwd realpath shred split touch \
  tsort uname uniq

TZ=UTC0
export TZ

mkdir -p dir1/dir2 r1 r2 && touch r1/f && ln -s dir1/dir2 ldir2 &&
touch -d @7 ref || framework_failure_

# Helpers that set up their own files and print the resulting state.
t_touch () { touch -d @5 f && touch "$@" f && stat -c '%X %Y' f; }
t_mkdir () { rm -rf d && mkdir "$@" d && stat -c %A d; }
t_mktemp () { (TMPDIR=.; export TMPDIR; mktemp -u "$@" fXXXX) |
              sed 's,f....\([^/]*\)$,fZZZZ\1,'; }
t_shred () { touch f && shred -n0 -v "$@" f && test ! -e f; }
t_split () { rm -f x* && seq 4 | split -l 2 "$@" && ls x*; }
t_ln () { rm -f a b b~ bx by && touch a && ln -s old b &&
          ln -s -b "$@" a b && ls b*; }
t_pwd () { (cd ldir2 && env -- pwd "$@"); }
t_tsort () { echo a b | tsort "$@"; }
t_uniq () { printf 'a x 1\nb y 1\nc y 1\nd z 2\n' | uniq "$@"; }
# Usage: t_update cp|mv SRC DST OPTION...
t_update () {
  p=$1 s=$2 d=$3; shift 3
  rm -f old new old~ new~ && echo old > old && echo new > new &&
  touch -d 2000-01-01 old && touch -d 2001-01-01 new &&
  $p "$@" $s $d && cat $d && { test ! -e $d~ || cat $d~; }
}

# Each line is: COMMAND == EQUIVALENT_COMMAND
# Both must succeed with the same output.  A line ending in a backslash
# continues on the next line.
while read line; do
  case $line in ''|'#'*) continue ;; esac
  cmd=${line%% == *}
  equiv=${line#* == }
  # Disable any tracing, so that it does not appear in the output.
  ({ set +x; } 2>/dev/null; eval "$cmd") < /dev/null > out 2>&1 ||
    { echo "failed: $cmd"; fail=1; }
  ({ set +x; } 2>/dev/null; eval "$equiv") < /dev/null > exp 2>&1 ||
    { echo "failed: $equiv"; fail=1; }
  compare exp out || { echo "differs: $cmd"; fail=1; }
done <<\EOF
uname -a -a == uname -a
uname -A -A == uname -A
uname -s -s == uname -s
uname --machine --machine == uname --machine
uname -p -p == uname -p
t_tsort -w -w == t_tsort -w
t_tsort -ww == t_tsort -w
date -d @1 -I -R == date -d @1 -R
date -d @1 -Iseconds --rfc-3339=ns == date -d @1 --rfc-3339=ns
date -d @1 -R --rfc-3339=seconds == date -d @1 --rfc-3339=seconds
date -d @1 --rfc-3339=ns --rfc-3339=date == date -d @1 --rfc-3339=date
t_touch -d @6 -d @7 == t_touch -d @7
t_touch -d bogus --date=@7 == t_touch -d @7
t_touch -t 197001010000.06 -t 197001010000.07 == t_touch -d @7
t_touch -r missing -r ref == t_touch -r ref
t_touch -a -a -d @7 == t_touch -a -d @7
t_touch -m -m -d @7 == t_touch -m -d @7
t_touch --time=atime --time=access -d @7 == t_touch -a -d @7
t_touch --time=atime --time=mtime -d @7 == t_touch -a -m -d @7
t_touch -c -c -d @7 == t_touch -c -d @7
t_mkdir -m 7 -m 751 == t_mkdir -m 751
t_mktemp -p nodir -p r1 == t_mktemp -p r1
t_mktemp --tmpdir=nodir --tmpdir=r1 == t_mktemp --tmpdir=r1
t_mktemp --suffix=.a --suffix=.b == t_mktemp --suffix=.b
t_mktemp --tmpdir=nodir --tmpdir == t_mktemp --tmpdir
t_shred -u --remove=unlink == t_shred --remove=unlink
t_shred --remove=unlink -u == t_shred -u
t_shred --remove=wipe --remove=unlink == t_shred --remove=unlink
t_shred -u -u == t_shred -u
t_split -a 3 -a 1 == t_split -a 1
t_split --additional-suffix=.a --additional-suffix=.b \
  == t_split --additional-suffix=.b
echo 1 | split --filter='echo first' --filter=cat == echo 1
t_ln -S x -S y == t_ln -S y
t_pwd -P -P --logical == t_pwd --logical
t_pwd --logical -P == t_pwd -P
realpath --relative-to=r1 --relative-to=r2 r1/f \
  == realpath --relative-to=r2 r1/f
realpath --relative-to=r2 --relative-base=r2 --relative-base=. r1/f \
  == realpath --relative-to=r2 --relative-base=. r1/f
realpath -s -L ldir2 == realpath -L ldir2
realpath --no-symlinks --logical ldir2 == realpath --logical ldir2
realpath -L -s ldir2 == realpath -s ldir2
t_uniq -f 2 -1 == t_uniq -1
t_uniq --skip-fields=2 -1 == t_uniq -1
t_uniq -1 -f 0 -2 == t_uniq -2
t_uniq -1 -uf 2 == t_uniq -u -f 2
t_uniq -s 4 +0 == t_uniq +0
t_uniq +0 -us4 == t_uniq -u -s 4
t_update cp old new -u --update=all == t_update cp old new --update=all
t_update cp old new --update=none -u --update=all \
  == t_update cp old new --update=all
t_update cp old new --update=all -u == t_update cp old new -u
t_update cp new old --update=none -u == t_update cp new old -u
t_update cp new old --update=none-fail -u == t_update cp new old -u
t_update cp new old --update=none -u -b == t_update cp new old -u -b
t_update mv old new -u --update=all == t_update mv old new --update=all
t_update mv old new --update=none -u --update=all \
  == t_update mv old new --update=all
t_update mv old new --update=all -u == t_update mv old new -u
t_update mv new old --update=none -u == t_update mv new old -u
t_update mv new old --update=none-fail -u == t_update mv new old -u
t_update mv new old --update=none -u -b == t_update mv new old -u -b
EOF

Exit $fail
