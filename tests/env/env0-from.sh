#!/bin/sh
# Verify env --env0-from.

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
print_ver_ env
uses_strace_

# reference the env(1) to test before $PATH is adjusted
envexe=$(cmd_exe 'env') || framework_failure_

CU_ENV0_FROM_PARENT=parent
CU_ENV0_FROM_REPLACE=parent
CU_ENV0_FROM_REMOVE=parent
export CU_ENV0_FROM_PARENT CU_ENV0_FROM_REPLACE CU_ENV0_FROM_REMOVE

printf '%s\0' \
  CU_ENV0_FROM_REPLACE=file \
  CU_ENV0_FROM_NEW=new \
  CU_ENV0_FROM_REMOVE=file >vars || framework_failure_

# Without -i, merge the file with the inherited environment.  Apply -u
# afterwards, and let command line assignments take final precedence.
QUOTING_STYLE=literal env --env0-from=vars -u CU_ENV0_FROM_REMOVE \
  CU_ENV0_FROM_REPLACE=operand >all || fail=1
grep -E '^CU_ENV0_FROM_(NEW|PARENT|REMOVE|REPLACE)=' all |
  sort >out || framework_failure_
cat <<\EOF >exp || framework_failure_
CU_ENV0_FROM_NEW=new
CU_ENV0_FROM_PARENT=parent
CU_ENV0_FROM_REPLACE=operand
EOF
compare exp out || fail=1

# With -i (or a mere -), use only the assignments read from the file.
QUOTING_STYLE=literal env --env0-from=vars -i >all || fail=1
sort all >out || framework_failure_
cat <<\EOF >exp || framework_failure_
CU_ENV0_FROM_NEW=new
CU_ENV0_FROM_REMOVE=file
CU_ENV0_FROM_REPLACE=file
EOF
compare exp out || fail=1
QUOTING_STYLE=literal env --env0-from=vars - >all || fail=1
sort all >out || framework_failure_
compare exp out || fail=1

# Preserve values containing newlines, and accept an empty variable name.
printf 'A=line 1\nline 2\0' >values || framework_failure_
env -i --env0-from=values -0 >out || fail=1
compare values out || fail=1
printf '=value\0' >empty-name || framework_failure_
env -i --env0-from=empty-name -0 >out || fail=1
compare empty-name out || fail=1

# Without -i, retain putenv-style replacement for duplicate names.
printf '%s\0' CU_ENV0_FROM_DUP=first CU_ENV0_FROM_DUP=last \
  >duplicates || framework_failure_
QUOTING_STYLE=literal env --env0-from=duplicates >all || fail=1
grep '^CU_ENV0_FROM_DUP=' all >out || framework_failure_
echo CU_ENV0_FROM_DUP=last >exp || framework_failure_
compare exp out || fail=1

# Check merging into an environment that already has duplicate and
# nonstandard entries.  Native Windows cannot pass those entries through
# its process environment block, and retains the system putenv merge path.
# Generate expected environments through an exec, since some systems add
# entries such as __CF_USER_TEXT_ENCODING when starting a process.
case $host_os in
  mingw* | windows*) ;;
  *)
    printf 'A=old1\0opaque\0A=old2\0B=old\0' >base \
      || framework_failure_
    printf 'A=new1\0C=new\0A=new2\0' >merge || framework_failure_
    env -i --env0-from=base \
      "$envexe" A=new2 C=new >exp || fail=1
    sort exp >exp-sorted || framework_failure_
    env -i --env0-from=base \
      "$envexe" --env0-from=merge >all || fail=1
    sort all >out || framework_failure_
    compare exp-sorted out || fail=1

    env -i --env0-from=base -u A C=operand D=new \
      "$envexe" >exp || fail=1
    sort exp >exp-sorted || framework_failure_
    env -i --env0-from=base \
      "$envexe" --env0-from=merge -u A C=operand D=new >all || fail=1
    sort all >out || framework_failure_
    compare exp-sorted out || fail=1

    printf 'A=one\0' >base-grow || framework_failure_
    printf 'B=two\0' >merge-grow || framework_failure_
    env -i --env0-from=base-grow \
      "$envexe" B=two C=three >exp || fail=1
    sort exp >exp-sorted || framework_failure_
    env -i --env0-from=base-grow \
      "$envexe" --env0-from=merge-grow C=three >all || fail=1
    sort all >out || framework_failure_
    compare exp-sorted out || fail=1
    ;;
esac

# With -i, preserve all entries byte-for-byte, including duplicate names,
# entries without '=', and empty entries.
printf 'A=first\0opaque\0A=last\0\0=value\0B=\0' >raw \
  || framework_failure_
env -i --env0-from=raw -0 >out || fail=1
compare raw out || fail=1
env -0 --env0-from=raw - >out || fail=1
compare raw out || fail=1

# Apply -u and command-line assignments without normalizing other entries.
printf 'opaque\0\0=value\0B=changed\0C=new\0' >exp \
  || framework_failure_
env -i --env0-from=raw -u A -0 B=changed C=new >out || fail=1
compare exp out || fail=1

# Appending beyond the loaded vector must update environ after reallocating.
printf 'A=one\0' >one || framework_failure_
printf 'A=one\0B=two\0' >exp || framework_failure_
env -i --env0-from=one -0 B=two >out || fail=1
compare exp out || fail=1

# Read '-' in binary mode from standard input.
printf 'A=stdin\0' >exp || framework_failure_
env -i --env0-from=- -0 <exp >out || fail=1
compare exp out || fail=1

# PATH loaded from the file must be used to find the command.
mkdir bin || framework_failure_
cat <<EOF >bin/env0-from-command || framework_failure_
#!$SHELL
echo found
EOF
chmod +x bin/env0-from-command || framework_failure_
printf 'PATH=%s\0' "$PWD/bin" >path || framework_failure_
echo found >exp || framework_failure_
env -i --env0-from=path env0-from-command >out || fail=1
compare exp out || fail=1

# An empty file makes no changes, unless -i also requests an empty base.
printf %s '' >empty || framework_failure_
env -i --env0-from=empty -0 >out || fail=1
compare /dev/null out || fail=1

# Ensure immunity to --env0-from inadvertently triggering
# env (and its exec'd command) acquiring a controlling terminal
# and thus being susceptible to signals from that terminal.
file=$PWD/empty
if strace -o trace -P "$file" dd if="$file" iflag=noctty 2>/dev/null &&
   grep 'O_NOCTTY' trace >/dev/null; then
  strace -o trace -P "$file" env -i --env0-from="$file" || fail=1
  grep 'O_NOCTTY' trace >/dev/null || fail=1
fi

# Without -i, append entries that have no name to look up.  Native Windows
# rejects such entries since its environment cannot represent them.
case $host_os in
  mingw* | windows*)
    printf 'not-an-assignment\0' >invalid || framework_failure_
    returns_ 125 env --env0-from=invalid >out 2>err || fail=1
    printf '\0' >invalid || framework_failure_
    returns_ 125 env --env0-from=invalid >out 2>err || fail=1
    ;;
  *)
    printf 'A=file1\0opaque\0\0A=file2\0B=new\0' >mixed \
      || framework_failure_
    env -i A=old "$envexe" -0 A=file2 B=new >exp || fail=1
    printf 'opaque\0\0' >>exp || framework_failure_
    sort -z exp >exp-sorted || framework_failure_
    env -i A=old "$envexe" \
      --env0-from=mixed -0 >all || fail=1
    sort -z all >out || framework_failure_
    compare exp-sorted out || fail=1
    ;;
esac

# The file must end in NUL.
printf 'A=unterminated' >invalid || framework_failure_
returns_ 125 env --env0-from=invalid >out 2>err || fail=1
returns_ 125 env --env0-from=does-not-exist >out 2>err || fail=1

# Invalid -u names are still diagnosed after loading variables from a file.
returns_ 125 env --env0-from=empty -u '' true || fail=1
returns_ 125 env --env0-from=empty -u A=B true || fail=1
returns_ 125 env -i --env0-from=empty -u '' true || fail=1
returns_ 125 env -i --env0-from=empty -u A=B true || fail=1

Exit $fail
