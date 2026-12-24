#!/bin/sh
# ensure chown and chgrp say "cannot access" for a missing operand,
# and "cannot dereference" only for a dangling symlink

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
print_ver_ chown chgrp

touch f &&
mkdir dir &&
ln -s no-such dangle &&
user=$(id -u) &&
group=$(id -g) || framework_failure_

for prog in chown chgrp; do
  case $prog in
    chown) owner=$user ;;
    chgrp) owner=$group ;;
  esac

  returns_ 1 $prog "+$owner" nosuch f/ dir/missing dangle 2> err || fail=1
  sed 's/: [^:]*$//' err > out || framework_failure_
  cat <<EOF > exp || framework_failure_
$prog: cannot access 'nosuch'
$prog: cannot access 'f/'
$prog: cannot access 'dir/missing'
$prog: cannot dereference 'dangle'
EOF
  compare exp out || fail=1

  # With -h, a missing operand is still reported as "cannot access".
  returns_ 1 $prog -h "+$owner" nosuch 2> err || fail=1
  sed 's/: [^:]*$//' err > out &&
  echo "$prog: cannot access 'nosuch'" > exp || framework_failure_
  compare exp out || fail=1

  # A directory operand that cannot be read is still changed.
  mkdir unreadable && chmod 0 unreadable || framework_failure_
  case $prog in
    chown) what=ownership ;;
    chgrp) what=group ;;
  esac
  for from in '' "--from=$user:$group"; do
    $prog -v $from "+$owner" unreadable > out || fail=1
    grep "^$what of 'unreadable' retained as " out || { cat out; fail=1; }
  done
  chmod 700 unreadable && rmdir unreadable || framework_failure_

  # With -R -v, each failed change, including those below the operand,
  # is reported on stdout, while the error goes to stderr.
  if test "$(id -u)" != 0 && ! id -G | grep -w 0 >/dev/null; then
    mkdir rd && touch rd/f || framework_failure_
    returns_ 1 $prog -R -v +0 rd > out 2> err || fail=1
    sed "s/ from .* to / to /" out > out2 || framework_failure_
    printf "failed to change $what of '%s' to 0\n" rd/f rd > exp ||
      framework_failure_
    sort exp > exp2 && sort out2 > out3 || framework_failure_
    compare exp2 out3 || fail=1
    grep -c "^$prog: changing $what of 'rd" err > count || fail=1
    test "$(cat count)" = 2 || fail=1
    rm -rf rd || framework_failure_
  fi
done

Exit $fail
