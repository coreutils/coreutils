#!/usr/bin/perl
# Simple dircolors tests.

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

use strict;

(my $program_name = $0) =~ s|.*/||;

# Turn off localization of executable's output.
@ENV{qw(LANGUAGE LANG LC_ALL)} = ('C') x 3;

my $limits = getlimits ();

my @Tests =
    (
     ['a', '-b', {IN => {k => "exec\n"}},
      {ERR => "dircolors: k:1: invalid line;  missing second token\n"},
      {EXIT => 1}],
     ['quote', '-b', {IN => "exec 'echo Hello;:'\n"},
      {OUT => "LS_COLORS='ex='\\''echo Hello;\\:'\\'':';\n"
      . "export LS_COLORS\n"}],
     ['other-wr', '-b', {IN => "owt 40;33\n"},
      {OUT => "LS_COLORS='tw=40;33:';\nexport LS_COLORS\n"}],
     ['term-1', '-b', {IN => "TERM none\nowt 40;33\n"},
      {OUT => "LS_COLORS='tw=40;33:';\nexport LS_COLORS\n"}],
     ['term-2', '-b', {IN => "TERM non*\nowt 40;33\n"},
      {OUT => "LS_COLORS='tw=40;33:';\nexport LS_COLORS\n"}],
     ['term-3', '-b', {IN => "TERM nomatch\nowt 40;33\n"},
      {OUT => "LS_COLORS='';\nexport LS_COLORS\n"}],
     ['term-4', '-b', {IN => "TERM N*match\nowt 40;33\n"},
      {OUT => "LS_COLORS='';\nexport LS_COLORS\n"}],
     ['term-5', '-b', {IN => "TERM []\nowt 40;33\n"},
      {OUT => "LS_COLORS='';\nexport LS_COLORS\n"}],

     ['colorterm-1', '-b', {ENV => 'COLORTERM=any'},
      {IN => "COLORTERM ?*\nowt 40;33\n"},
      {OUT => "LS_COLORS='tw=40;33:';\nexport LS_COLORS\n"}],

     ['colorterm-2', '-b', {ENV => 'COLORTERM='},
      {IN => "COLORTERM ?*\nowt 40;33\n"},
      {OUT => "LS_COLORS='';\nexport LS_COLORS\n"}],

     # The built-in database is filtered by TERM and COLORTERM too.
     ['builtin-no-term', '-b', {ENV => 'COLORTERM='},
      {OUT => "LS_COLORS='';\nexport LS_COLORS\n"}],
     ['builtin-unknown-term', '-c',
      {ENV => 'TERM=no-such-terminal COLORTERM='},
      {OUT => "setenv LS_COLORS ''\n"}],
     ['builtin-unknown-term-ls', '--print-ls-colors',
      {ENV => 'TERM=no-such-terminal COLORTERM='}, {OUT => ""}],

     ['print-clash1', '-p', '--print-ls',
      {ERR => "dircolors: options --print-database and --print-ls-colors " .
              "are mutually exclusive\n" .
              "Try 'dircolors --help' for more information.\n"},
      {EXIT => 1}],
     ['print-clash2', '-b', '--print-database',
      {ERR => "dircolors: the options to output non shell syntax,\n" .
              "and to select a shell syntax are mutually exclusive\n" .
              "Try 'dircolors --help' for more information.\n"},
      {EXIT => 1}],

     ['unrecognized-1', '-b', {IN => {f => "TERM *\nUNRECOGNIZED 1\n"}},
      {ERR => "dircolors: f:2: unrecognized keyword 'UNRECOGNIZED'\n"},
      {EXIT => 1}],

     ['missing-file', '-b', 'missing',
      {ERR => "dircolors: missing: $limits->{ENOENT}\n"},
      {EXIT => 1}],

     ['print-ls-colors', '--print-ls-colors', {IN => "OWT 40;33\n"},
      {OUT => "\x1B[40;33mtw\t40;33\x1B[0m\n"}],
     # No output at all when there are no entries.
     ['print-ls-colors-empty', '--print-ls-colors', {IN => ""},
      {OUT => ""}],
     ['print-ls-colors-comment', '--print-ls-colors',
      {IN => "# comment\n"}, {OUT => ""}],
     ['print-ls-colors-no-term', '--print-ls-colors',
      {IN => "TERM nomatch\nDIR 01;34\n"}, {OUT => ""}],

     ['csh-history-sub-1', '-c',
      {IN => "*.a!#^:s\\LS_COLORS\\' ; touch ./a; echo '\n"},
      {OUT => ("setenv LS_COLORS '*.a'\\!'#\\^\\:s\\LS_COLORS\\'\\''=; "
               . "touch ./a; echo '\\'':'\n")}],
     ['csh-history-sub-2', '-c', {IN => "*.a\xB1!b 01;31\n"},
      {OUT => "setenv LS_COLORS '*.a\xB1'\\!'b=01;31:'\n"}],

     ['sh-no-history-sub-1', '-b', {IN => "*.a!b 01;31\n"},
      {OUT => "LS_COLORS='*.a!b=01;31:';\nexport LS_COLORS\n"}],

     # A trailing backslash, or a '^' not followed by a character that ls
     # accepts as a control character, must be escaped.  Otherwise ls either
     # rejects the whole of LS_COLORS, or takes the following entry as part
     # of this one.
     ['esc-backslash', '-b', {IN => "owt 40;33\\\nnorm 01\n"},
      {OUT => "LS_COLORS='tw=40;33\\\\:no=01:';\nexport LS_COLORS\n"}],
     ['esc-caret', '-b', {IN => "owt 40;33^\n"},
      {OUT => "LS_COLORS='tw=40;33\\^:';\nexport LS_COLORS\n"}],
     ['esc-caret-operand', '-b', {IN => "owt ^1\n"},
      {OUT => "LS_COLORS='tw=\\^1:';\nexport LS_COLORS\n"}],
     ['esc-caret-key', '-b', {IN => "*.a^ 40;33\n"},
      {OUT => "LS_COLORS='*.a\\^=40;33:';\nexport LS_COLORS\n"}],

     # Already valid LS_COLORS escapes are passed through unchanged.
     ['esc-keep-backslash', '-b', {IN => "owt a\\\\b\n"},
      {OUT => "LS_COLORS='tw=a\\\\b:';\nexport LS_COLORS\n"}],
     ['esc-keep-caret', '-b', {IN => "leftcode ^[[\nowt ^^\n"},
      {OUT => "LS_COLORS='lc=^[[:tw=^^:';\nexport LS_COLORS\n"}],

     # CAREFUL: always specify the -b option, unless explicitly testing
     # for csh syntax output, or --print-ls-color output.
    );

my $save_temps = $ENV{DEBUG};
my $verbose = $ENV{VERBOSE};

my $prog = 'dircolors';
my $fail = run_tests ($program_name, $prog, \@Tests, $save_temps, $verbose);
exit $fail;
