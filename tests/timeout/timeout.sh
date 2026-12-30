#!/bin/sh
# Validate timeout basic operation

# Copyright (C) 2008-2026 Free Software Foundation, Inc.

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
print_ver_ timeout env
require_trap_signame_

# no timeout
timeout 10 true || fail=1

# no timeout (suffix check)
timeout 1d true || fail=1

# disabled timeout
timeout 0 true || fail=1

# exit status propagation
returns_ 2 timeout 10 $SHELL -c 'exit 2' || fail=1

# timeout
returns_ 124 timeout .1 sleep 10 || fail=1

# exit status propagation even on timeout
# exit status should be 128+TERM
returns_ 124 timeout --preserve-status .1 sleep 10 && fail=1

# kill delay. Note once the initial timeout triggers,
# the exit status will be 124 even if the command
# exits on its own accord.
# exit status should be 128+KILL
returns_ 124 timeout -s0 -k1 .1 sleep 10 && fail=1
# Ensure a consistent exit status with --foreground
returns_ 124 timeout --foreground -s0 -k1 .1 sleep 10 && fail=1

# Keep handling SIGALRM after sending it to the process group.
# Also use a tiny kill delay to check that its SIGALRM is not discarded.
for delay in .1 1e-9; do
  returns_ 137 timeout -s ALRM -k $delay .1 \
    env --ignore-signal=ALRM sleep 10 || fail=1
done

# Keep handling SIGCHLD so the command's exit wakes the monitor.
returns_ 124 timeout -s KILL 10 timeout -s CHLD .1 sleep .5 || fail=1

# Ensure 'timeout' is immune to parent's SIGCHLD handler
# Use a subshell and an exec to work around a bug in FreeBSD 5.0 /bin/sh.
(
  trap '' CHLD

  exec timeout 10 true
) || fail=1

# Don't be confused when starting off with a child (Bug#9098).
# Run timeout in a separate session so its exit can't orphan the
# test's process group and trigger a group-wide SIGHUP.  With setsid
# on sleep instead, timeout could exit before the child calls setsid.
if setsid true; then
  out=$(sleep .1 & exec setsid timeout .5 $SHELL -c 'sleep 2; echo foo')
  status=$?
  test "$out" = "" && test $status = 124 || fail=1
fi

# Verify --verbose output
cat > exp <<\EOF
timeout: sending signal 0 to command 'sleep'
timeout: sending signal KILL to command 'sleep'
EOF
for opt in -v '--foreground --quiet --verbose'; do
  timeout $opt -s0 -k .1 .1 sleep 10 2> errt
  sed '/^Killed/d' < errt > err || framework_failure_
  compare exp err || fail=1
done

# A final --quiet suppresses timeout's diagnostics and preserves the
# command's stderr and exit status.
echo child > exp || framework_failure_
timeout -v --quiet -p -s0 .1 $SHELL -c 'echo child >&2; sleep .3; exit 42' 2>err
test $? = 42 || fail=1
compare exp err || fail=1

# Ensure we propagate all terminating signals.
# Specifically here we're testing that SIGPIPE is handled.
# I.e., that we're not killed by the SIGPIPE (and leave the sleep running).
# timeout would exit with 141 usually if SIGPIPE wasn't being handled.
echo 124 > timeout.exp || framework_failure_
for opt in '' '--foreground'; do
  { timeout -s KILL 10 timeout $opt -v .1 sleep 10 2>&1
    echo $? >timeout.status; } | :
  compare timeout.exp timeout.status || fail=1
done
# Before coreutils 9.10, these signals terminated timeout itself,
# and left the command running.  https://bugs.debian.org/1076047
command_started() { sleep "$1"; test -s command.pid; }
for sig in USR1 USR2 ILL SYS VTALRM XCPU; do
  rm -f command.pid || framework_failure_
  (ulimit -c 0
   exec timeout -v 20 $SHELL -c 'echo $$ >command.pid; exec sleep 20'
  ) 2>err & pid=$!
  retry_delay_ command_started .1 6 || framework_failure_
  kill -$sig $pid || framework_failure_
  wait $pid
  grep "sending signal $sig to command" err || { cat err; fail=1; }
  command_pid=$(cat command.pid)
  kill -0 $command_pid 2>/dev/null && { fail=1; kill $command_pid; }
done

# Ensure we don't catch/propagate ignored signals
(trap '' PIPE && timeout 10 yes |:) 2>&1 |
  grep 'Broken pipe' >/dev/null || fail=1

# A diagnostic exceeding the file-size limit must not loop on SIGXFSZ.
if (trap - XFSZ && ulimit -f 0) 2>/dev/null; then
  returns_ 124 timeout -s KILL 10 $SHELL -c '
    trap - XFSZ
    ulimit -f 0 || exit 1
    exec timeout --foreground -v .1 sleep 10 2>err
  ' || fail=1
fi

# Quiet mode must signal the command and its group even with blocked stderr.
file_seen() { sleep "$1"; test -s "$file"; }
file=term.seen
env -u PPID timeout -q 10 $SHELL -c '
  exec 2>/dev/null  # ensure no "Terminated" message blocks the trap
  trap "echo 1 >term.seen" TERM
  yes "$PPID"
  :    # Prevent shell exec optimization from discarding traps
' 2>&1 |
  { read -r pid && test "$pid" -gt 1 ||
      framework_failure_ "invalid PPID '$pid'"
    # wait .1s for yes(1) to fill the pipe
    sleep .1 && kill -ALRM "$pid" &&
      retry_delay_ file_seen .01 10 || touch term.missed
  } || Exit $?
test -e term.missed && fail=1

# A group-wide SIGKILL must also work with blocked stderr.
# Redirect in a subshell so a waiting shell's "Killed" diagnostic
# cannot block on the filled pipe before recording the exit status.
file=kill.status
{ (exec timeout -q -s KILL .1 yes 2>&1)
  echo $? >kill.status; } |
  { retry_delay_ file_seen .1 6 || touch kill.missed; }
test -e kill.missed && fail=1
echo 137 > kill.exp || framework_failure_
compare kill.exp kill.status || fail=1

# Quiet mode must escalate with blocked stderr in either process-group mode.
file=kill-after.status
for opt in '' --foreground; do
  rm -f "$file"
  { (exec timeout -q $opt -s0 -k .1 .1 yes 2>&1)
    echo $? >"$file"; } |
    { retry_delay_ file_seen .1 6 || touch kill-after.missed; }
  test -e kill-after.missed && fail=1
  compare kill.exp "$file" || fail=1
done

Exit $fail
