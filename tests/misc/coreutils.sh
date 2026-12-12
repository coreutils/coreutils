#!/bin/sh
# Verify behavior of separate coreutils multicall binary

# Copyright (C) 2014-2026 Free Software Foundation, Inc.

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
print_ver_ coreutils

cp -s "$(cmd_exe coreutils)" blah || skip_ 'multicall binary is disabled'

# Yes outputs all its params so is good to verify argv manipulations
echo 'y' > exp &&
coreutils --coreutils-prog=yes | head -n10 | uniq > out || framework_failure_
compare exp out || fail=1

# A dispatcher name, including a prefixed one, takes a program operand.
ln -s blah "gcoreutils$EXEEXT" || framework_failure_
echo 'two words ls' > exp || framework_failure_
for cu in coreutils "./gcoreutils$EXEEXT"; do
  $cu yes 'two words' ls | head -n1 > out
  compare exp out || fail=1
done
"./gcoreutils$EXEEXT" --coreutils-prog-shebang=yes renamed 'two words' ls |
  head -n1 > out
compare exp out || fail=1

# With no script operand there is no argument to replace, but the shebang
# form must still select the built-in.  Skipping two arguments assigned to
# argv[argc], overwriting the null pointer that terminates argv, and left
# the built-in with no arguments at all.
echo 'y' > exp || framework_failure_
coreutils --coreutils-prog-shebang=yes | head -n1 > out
compare exp out || fail=1

# Ensure an explicit argv[0] with known dispatcher name is supported
for cmd in 'true' '-true'; do
  env -a "$cmd" coreutils || fail=1
done

# The installed name 'install' selects the ginstall built-in.
if coreutils --coreutils-prog=ginstall --version > exp 2>/dev/null; then
  coreutils --coreutils-prog=install --version > out || fail=1
  compare exp out || fail=1
  coreutils install --version > out || fail=1
  compare exp out || fail=1
fi

# A link named after a built-in passes even a known program name through.
ln -s blah yes || framework_failure_
echo yes > exp || framework_failure_
./yes yes | head -n1 > out
compare exp out || fail=1

# A login-style argv[0] selects the built-in before processing arguments.
coreutils --list > progs || fail=1
if grep '^true$' progs >/dev/null; then
  env -a -true ./blah >out 2>&1 || fail=1
  compare /dev/null out || fail=1
fi
if grep '^false$' progs >/dev/null; then
  for name in -false -/bin/false; do
    returns_ 1 env -a "$name" ./blah >out 2>&1 || fail=1
    compare /dev/null out || fail=1
  done
fi

# Strip just one leading '-', and leave a '-' after a slash intact.
echo "coreutils: unknown program '-false'" > exp || framework_failure_
returns_ 1 env -a --false ./blah 2>err || fail=1
compare exp err || fail=1
ln -s blah ./-false || framework_failure_
returns_ 1 ./-false 2>err || fail=1
compare exp err || fail=1

# Ensure empty arg is rejected
returns_ 1 coreutils $unset_command || fail=1

# Ensure if incorrect program passed, we diagnose
echo "coreutils: unknown program 'blah'" > exp || framework_failure_

returns_ 1 coreutils --coreutils-prog='blah' --help 2>err || fail=1
compare exp err || fail=1
returns_ 1 coreutils blah --help 2>err || fail=1
compare exp err || fail=1

returns_ 1 ./blah 2>err || fail=1
compare exp err || fail=1
returns_ 1 ./blah --version 2>err || fail=1
compare exp err || fail=1
returns_ 1 ./blah yes --version 2>err || fail=1
compare exp err || fail=1
returns_ 1 ./blah --coreutils-prog=yes --version 2>err || fail=1
compare exp err || fail=1
returns_ 1 ./blah --coreutils-prog-shebang=yes renamed --version 2>err || fail=1
compare exp err || fail=1

Exit $fail
