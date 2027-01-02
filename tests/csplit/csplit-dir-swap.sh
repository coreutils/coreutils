#!/bin/sh
# Keep csplit's output and cleanup in the original directory.

# Copyright (C) 2027 Free Software Foundation, Inc.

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
print_ver_ csplit

mkfifo_or_skip_ in
cleanup_() { kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; pid=; }
created_() { sleep "$1"; test -e parts/xx00; }

echo keep > saved && echo END > matched || framework_failure_

# Replace the directory after csplit opens its first output file, while
# it waits for input.  Exercise directories specified via both -f and -b.
for opt in -s -sz; do
  for name in '-f parts/xx' '-f parts -b /xx%02d'; do
    mkdir parts || framework_failure_
    csplit $opt $name - /END/ <in 2>err & pid=$!
    exec 3>in || framework_failure_
    retry_delay_ created_ .01 9 || framework_failure_
    mv parts original && mkdir parts && cp saved parts/xx00 ||
      framework_failure_

    # Either fail to match, or elide the empty file and reuse its name.
    case $opt in
      -s)  echo line >&3; status=1;;
      -sz) echo END >&3;  status=0;;
    esac
    exec 3>&-
    returns_ "$status" wait "$pid" || fail=1
    pid=

    compare saved parts/xx00 || fail=1
    case $opt in
      -s)  test ! -e original/xx00 || fail=1;;
      -sz) compare matched original/xx00 || fail=1;;
    esac
    rm -rf parts original || framework_failure_
  done
done

Exit $fail
