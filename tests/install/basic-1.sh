#!/bin/sh
# Basic tests for "install".

# Copyright (C) 1998-2026 Free Software Foundation, Inc.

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
print_ver_ ginstall
skip_if_root_
getlimits_

dir=dir
file=file

rm -rf $dir $file || framework_failure_
mkdir -p $dir || framework_failure_
echo foo > $file || framework_failure_

# Check 'install' when the given source and destination are the same.
# Ensure that no backups are created.
cat <<EOF >exp || framework_failure_
ginstall: '$file' and '$file' are the same file
EOF
for backup in '' off t nil never; do
  test -n "$backup" && backup=--backup=$backup
  returns_ 1 ginstall $backup $file $file >out 2>err || fail=1
  compare /dev/null out || fail=1
  compare exp err || fail=1
  set -- "$file"*
  test -f "$1" || set --
  test $# -eq 1 || fail=1
done

ginstall $file $dir || fail=1
# Make sure the source file still exists.
test -f $file || fail=1
# Make sure the dest file has been created.
test -f $dir/$file || fail=1

# Make sure strip works.
dd=dd$EXEEXT
dd2=dd2$EXEEXT

just_built_dd=$abs_top_builddir/src/$dd

test -r "$just_built_dd" || skip_ "Missing $just_built_dd binary"

cp "$just_built_dd" . &&
cp $dd $dd2 || framework_failure_

strip=-s
if ! strip $dd2; then
  ! single_binary_build_ \
    && warn_ "Warning: Your strip command doesn't seem to work,
so skipping the test of install's --strip option."
  strip=
fi

# This test would fail with 3.16s when using versions of strip that
# don't work on read-only files (the one from binutils works fine).
ginstall $strip -c -m 555 $dd $dir || fail=1
# Make sure the source file is still around.
test -f $dd || fail=1

# Make sure that the destination file has the requested permissions.
mode=$(ls -l $dir/$dd|cut -b-10)
test "$mode" = -r-xr-xr-x || fail=1

# Ensure there are no issues with posix_spawnp() and large $PATHs
# which we saw when initially changing from execvp() to posix_spawnp().
PATH=$(printf '%4001s' '' | sed 's/\(.\{79\}\)./\1:/g'):$PATH \
  ginstall $strip -c -m 555 $dd $dir || fail=1

# These failed in coreutils CVS from 2004-06-25 to 2004-08-11.
ginstall -d . || fail=1
ginstall -d newdir || fail=1
test -d newdir || fail=1
ginstall -d newdir1 newdir2 newdir3 || fail=1
test -d newdir1 || fail=1
test -d newdir2 || fail=1
test -d newdir3 || fail=1

# This fails because mkdir-p.c's make_dir_parents fails to return to its
# initial working directory ($iwd) after creating the first argument, and
# hence cannot do anything meaningful with the following relative-named dirs.
iwd=$(pwd)
mkdir sub || fail=1
(cd sub &&
 chmod 0 . &&
 returns_ 1 ginstall -d "$iwd/xx/yy" rel/sub1 rel/sub2 2> /dev/null
) || fail=1
chmod 755 sub

# Ensure that the first argument-dir has been created.
test -d xx/yy || fail=1

# Make sure that the 'rel' directory was not created...
test -d sub/rel && fail=1
# and make sure it was not created in the wrong place.
test -d xx/rel && fail=1

# Test that we can install from an unreadable directory with an
# inaccessible parent.  coreutils 5.97 fails this test.
# Perform this test only if "." is on a local file system.
# Otherwise, it would fail e.g., on an NFS-mounted file system.
if is_local_dir_ .; then
  mkdir -p sub1/d || fail=1
  (cd sub1/d && chmod a-r . && chmod a-rx .. &&
   ginstall -d "$iwd/xx/zz" rel/a rel/b) || fail=1
  chmod 755 sub1 sub1/d || fail=1
  test -d xx/zz || fail=1
  test -d sub1/d/rel/a || fail=1
  test -d sub1/d/rel/b || fail=1
fi

touch file || fail=1
ginstall -Dv file sub3/a/b/c/file >out 2>&1 || fail=1
compare - out <<\EOF || fail=1
ginstall: creating directory 'sub3'
ginstall: creating directory 'sub3/a'
ginstall: creating directory 'sub3/a/b'
ginstall: creating directory 'sub3/a/b/c'
'file' -> 'sub3/a/b/c/file'
EOF

# Test -D together with -t (available since coreutils >= 8.23).
# Let ginstall create a completely new destination hierarchy.
ginstall -t sub4/a/b/c -Dv file >out 2>&1 || fail=1
compare - out <<\EOF || fail=1
ginstall: creating directory 'sub4'
ginstall: creating directory 'sub4/a'
ginstall: creating directory 'sub4/a/b'
ginstall: creating directory 'sub4/a/b/c'
'file' -> 'sub4/a/b/c/file'
EOF

# Ensure that -D with an already existing file as -t's option argument fails.
touch sub4/file_exists || framework_failure_
ginstall -t sub4/file_exists -Dv file >out 2>&1 && fail=1
compare - out <<\EOF || fail=1
ginstall: failed to access 'sub4/file_exists': Not a directory
EOF

# Ensure that -D with an already existing directory for -t's option argument
# succeeds.
mkdir sub4/dir_exists || framework_failure_
touch sub4/dir_exists || framework_failure_
ginstall -t sub4/dir_exists -Dv file >out 2>&1 || fail=1
compare - out <<\EOF || fail=1
'file' -> 'sub4/dir_exists/file'
EOF

# Ensure omitted directories are diagnosed
returns_ 1 ginstall . . 2>err || fail=1
printf '%s\n' "ginstall: omitting directory '.'" >exp || framework_failure_
compare exp err || fail=1

# Ensure correct diagnostic for failing to create dir
mkdir -m 111 sub-ro || framework_failure_
if ! mkdir sub-ro/d; then
  returns_ 1 ginstall -d sub-ro/d 2>err || fail=1
  grep 'cannot create directory' err || { cat err; fail=1; }
fi

# Test install with --mode=+w (relative mode) ignores umask
umask 0022 || framework_failure_
touch file1 || framework_failure_
ginstall file1 file2 --mode=+w || fail=1
# Check that file2 has permissions --w--w--w-
mode=$(ls -l file2|cut -b-10)
test "$mode" = --w--w--w- || fail=1

# Test comma-separated mode strings (like chmod)
touch file3 || framework_failure_
ginstall file3 file4 --mode='ug+rw,o+r' || fail=1
# Check that file4 has permissions -rw-rw-r--
mode=$(ls -l file4|cut -b-10)
test "$mode" = -rw-rw-r-- || fail=1

# Test comma-separated mode with directory creation
ginstall -d testdir --mode='u+rwx,g+rx,o+r' || fail=1
# Check that testdir has permissions drwxr-xr--
mode=$(ls -ld testdir|cut -b-10)
test "$mode" = drwxr-xr-- || fail=1

# coreutils-9.12 and earlier would accept (uid_t) -1 and (gid_t) -1 for the
# --owner and --group arguments, respectively, while leaving the ownership of
# created files unchanged, instead of diagnosing them as invalid.  Note that
# this bug occurred on most platforms where these types are unsigned; however
# POSIX allows them to be signed, so check that first.
if test -z "$UID_T_MIN"; then
  echo "ginstall: invalid user '$UID_T_MAX'" >exp-err || framework_failure_
  returns_ 1 ginstall --owner $UID_T_MAX file1 testdir >out 2>err || fail=1
  compare /dev/null out || fail=1
  compare exp-err err || fail=1
  returns_ 1 test -f testdir/file1 || fail=1
fi
if test -z "$GID_T_MIN"; then
  echo "ginstall: invalid group '$GID_T_MAX'" >exp-err || framework_failure_
  returns_ 1 ginstall --group $GID_T_MAX file1 testdir >out 2>err || fail=1
  compare /dev/null out || fail=1
  compare exp-err err || fail=1
  returns_ 1 test -f testdir/file1 || fail=1
fi

# -d -v reports every directory it creates, including missing parents.
mkdir vd || framework_failure_
ginstall -d -v vd vd/a/b vx p/./q r//s >out 2>&1 || fail=1
compare - out <<\EOF || fail=1
ginstall: creating directory 'vd/a'
ginstall: creating directory 'vd/a/b'
ginstall: creating directory 'vx'
ginstall: creating directory 'p'
ginstall: creating directory 'p/./q'
ginstall: creating directory 'r'
ginstall: creating directory 'r//s'
EOF

# --target-directory is rejected with --directory.
echo 'ginstall: target directory not allowed when installing a directory' \
  > exp || framework_failure_
for opts in '-d -t vd' '-t vd -d' '-dt vd' '--directory --target-directory=vd'
do
  returns_ 1 ginstall $opts td-new 2>err || fail=1
  head -n1 err > err1 || framework_failure_
  compare exp err1 || fail=1
  test -e td-new && fail=1
  test -e vd/td-new && fail=1
done

# A destination symlink to the source is replaced, leaving the source intact.
for opts in '' -C -b; do
  rm -f src e e~ && echo data > src && ln -s src e || framework_failure_
  ginstall -m644 $opts src e || fail=1
  test -h e && fail=1
  test "$(cat e)" = data || fail=1
  test "$(cat src)" = data || fail=1
  test "$opts" = -b && { test -h e~ || fail=1; }
done
# ... but installing through such a symlink onto the source is refused.
rm -f e && ln -s src e || framework_failure_
echo "ginstall: 'e' and 'src' are the same file" > exp || framework_failure_
returns_ 1 ginstall e src 2>err || fail=1
compare exp err || fail=1
test "$(cat src)" = data || fail=1

# A backed up destination is not reported as removed.
mkdir vb || framework_failure_
for opts in '-b src dest' '--backup=numbered src dest' '-b -t vb src' \
            '--backup=none src dest'; do
  echo old > dest && echo old > vb/src || framework_failure_
  ginstall -v $opts > out || fail=1
  case $opts in
    -b\ -t*) echo "'src' -> 'vb/src' (backup: 'vb/src~')" ;;
    -b*) echo "'src' -> 'dest' (backup: 'dest~')" ;;
    *numbered*) echo "'src' -> 'dest' (backup: 'dest.~1~')" ;;
    *) printf "removed 'dest'\n'src' -> 'dest'\n" ;;
  esac > exp
  compare exp out || fail=1
done

# More than one target directory is rejected, even if it is the same one.
mkdir mt1 mt2 || framework_failure_
echo 'ginstall: multiple target directories specified' > exp ||
  framework_failure_
for opts in '-t mt1 -t mt2' '-t mt1 -t mt1' '--target-directory=mt1 -t mt2' \
            '-t missing -t mt2' '-T -t mt1 -t mt2'; do
  returns_ 1 ginstall $opts src 2>err || fail=1
  compare exp err || fail=1
  test -e mt1/src || test -e mt2/src && fail=1
done

Exit $fail
