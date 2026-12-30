#!/bin/sh
# Test whether mv -n works as documented (not overwrite target).

# Copyright (C) 2006-2026 Free Software Foundation, Inc.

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


# test miscellaneous combinations of -f -i -n parameters
touch a b || framework_failure_
echo "renamed 'a' -> 'b'" > out_move
> out_empty

# ask for overwrite, answer no
touch a b || framework_failure_
echo n | mv -vi a b 2>/dev/null > out1 || fail=1
compare out1 out_empty || fail=1

# ask for overwrite, answer yes
touch a b || framework_failure_
echo y | mv -vi a b 2>/dev/null > out2 || fail=1
compare out2 out_move || fail=1

# -n wins (as the last option)
touch a b || framework_failure_
echo y | mv -vin a b 2>/dev/null > out3 || fail=1
compare out3 out_empty || fail=1

# -n wins (non verbose)
touch a b || framework_failure_
echo y | mv -in a b 2>err3 > out3 || fail=1
compare out3 out_empty || fail=1
compare /dev/null err3 || fail=1

# -n wins (as the last option)
touch a b || framework_failure_
echo y | mv -vfn a b 2>/dev/null > out4 || fail=1
compare out4 out_empty || fail=1

# -n wins (as the last option)
touch a b || framework_failure_
echo y | mv -vifn a b 2>/dev/null > out5 || fail=1
compare out5 out_empty || fail=1

# options --backup and --no-clobber are mutually exclusive
touch a || framework_failure_
returns_ 1 mv -bn a b 2>/dev/null || fail=1
# options --backup and --update=none{,-fail} are mutually exclusive
returns_ 1 mv -b --update=none a b 2>/dev/null || fail=1
returns_ 1 mv -b --update=none-fail a b 2>/dev/null || fail=1

# A dangling symlink destination is checked itself, not its referent.
# The link is created last, so it is not older than the file for -u.
for opt in -n --update=none --update=none-fail -u -i; do
  rm -f a b && touch a && ln -s missing b || framework_failure_
  case $opt in
    --update=none-fail) ret=1 ;;
    *) ret=0 ;;
  esac
  echo n | returns_ $ret mv $opt a b 2>/dev/null || fail=1
  test -L b && test -f a || fail=1
done

# A dangling symlink destination is backed up.
rm -f a b && touch a && ln -s missing b || framework_failure_
mv -b a b || fail=1
test -L b~ && test -f b && test ! -L b || fail=1

# A directory cannot replace a newer dangling symlink with -u.
mkdir d t && ln -s missing t/d || framework_failure_
returns_ 1 mv -u d t 2>/dev/null || fail=1
test -L t/d && test -d d || fail=1

Exit $fail
