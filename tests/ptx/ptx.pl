#!/usr/bin/perl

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

use strict;

my $prog = 'ptx';

# Turn off localization of executable's output.
@ENV{qw(LANGUAGE LANG LC_ALL)} = ('C') x 3;

my @Tests =
(
["1tok", '-w10', {IN=>"bar\n"},     {OUT=>"        bar\n"}],
["2tok", '-w10', {IN=>"foo bar\n"}, {OUT=>"     /   bar\n        foo/\n"}],

# -f folds both the word regexp and the input via a translation table.
["fold-word", '-f -w10 -W bar', {IN=>"BaR\n"}, {OUT=>"        BaR\n"}],

# Ensure -w overrides -t
["width-1", '-t -w10', {IN=>"bar\n"},     {OUT=>" " x  8 . "bar\n"}],
# Ensure default width is 72
["width-3", '',        {IN=>"bar\n"},     {OUT=>" " x 39 . "bar\n"}],
# Ensure default width is 100 with -t
["width-2", '-t',      {IN=>"bar\n"},     {OUT=>" " x 53 . "bar\n"}],

# with coreutils-6.12 and earlier, this would infloop with -wN, N < 10
["narrow", '-w2', {IN=>"qux\n"},    {OUT=>"      qux\n"}],
["narrow-g", '-g1 -w2', {IN=>"ta\n"}, {OUT=>"  ta\n"}],

# with coreutils-6.12 and earlier, this would act like "ptx F1 F1"
["2files", '-g1 -w1', {IN=>{F1=>"a"}}, {IN=>{F2=>"b"}}, {OUT=>"  a\n  b\n"}],

# with coreutils-8.22 and earlier, the --format long option would
# fall through into the --help case.
["format-r", '--format=roff', {IN=>"foo\n"},
                              {OUT=>".xx \"\" \"\" \"foo\" \"\"\n"}],
["format-t", '--format=tex',  {IN=>"foo\n"},
                              {OUT=>"\\xx {}{}{foo}{}{}\n"}],
# Unambiguous abbreviations of the --format argument are accepted.
["format-r-abbr", '--format=r', {IN=>"foo\n"},
                              {OUT=>".xx \"\" \"\" \"foo\" \"\"\n"}],
["format-t-abbr", '--format=te', {IN=>"foo\n"},
                              {OUT=>"\\xx {}{}{foo}{}{}\n"}],

# with coreutils-8.28 and earlier, the -S option would infloop with
# matches of zero-length.
["S-infloop", '-S \^', {IN=>"a\n"}, {EXIT=>1},
                       {ERR_SUBST=>'s/^.*reg.*ex.*length zero.*$/regexlzero/'},
                       {ERR=>"regexlzero\n"}],

["S-bad-regex", '-S [', {IN=>"a\n"}, {EXIT=>1},
                        {ERR=> ("$prog: Invalid regular " .
                                "expression (for regexp '[')\n")}],
["W-bad-regex", '-W [', {IN=>"a\n"}, {EXIT=>1},
                        {ERR=> ("$prog: Invalid regular " .
                                "expression (for regexp '[')\n")}],

# Whitespace in an output field is printed as a single space.
["ws-space", '-w30', {IN=>"ab\tcd\x0bef\fg\rh\n"},
 {OUT=>"                  ab cd ef g h\n"
     . "             ab   cd ef g h\n"
     . "          ab cd   ef g h\n"
     . "       ab cd ef   g h\n"
     . "     ab cd ef g   h\n"}],
["ws-space-T", '-T', {IN=>"ab\tcd ef\n"},
 {OUT=>"\\xx {}{}{ab}{ cd ef}{}\n"
     . "\\xx {}{ab}{cd}{ ef}{}\n"
     . "\\xx {}{ab cd}{ef}{}{}\n"}],
["ws-space-O", '-O', {IN=>"ab\tcd ef\n"},
 {OUT=>".xx \"\" \"\" \"ab cd ef\" \"\"\n"
     . ".xx \"\" \"ab\" \"cd ef\" \"\"\n"
     . ".xx \"\" \"ab cd\" \"ef\" \"\"\n"}],
# Likewise for a keyword that spans a tab.
["ws-space-W", "-w20 -W '[^ ]+'", {IN=>"ab\tcd ef\n"},
 {OUT=>"             ab cd ef\n     ab cd   ef\n"}],

# -w and -g take C integers, including octal and hexadecimal.
["w-hex", '-w 0xa', {IN=>"bar\n"}, {OUT=>" " x 8 . "bar\n"}],
["w-octal", '-w 012', {IN=>"foo bar\n"}, {OUT=>"     /   bar\n        foo/\n"}],
["w-plus", "-w ' +10'", {IN=>"foo bar\n"},
 {OUT=>"     /   bar\n        foo/\n"}],
["g-hex", '-g 0X1 -w2', {IN=>"ta\n"}, {OUT=>"  ta\n"}],
["w-bad-octal", '-w 08', {IN=>""}, {EXIT=>1},
 {ERR=>"$prog: invalid line width: '08'\n"}],
["w-no-hex-digits", '-w 0x', {IN=>""}, {EXIT=>1},
 {ERR=>"$prog: invalid line width: '0x'\n"}],
["w-trailing-blank", "-w '5 '", {IN=>""}, {EXIT=>1},
 {ERR=>"$prog: invalid line width: '5 '\n"}],
["w-sign-after-prefix", '-w 0x+5', {IN=>""}, {EXIT=>1},
 {ERR=>"$prog: invalid line width: '0x+5'\n"}],
["g-exponent", '-g 1e1', {IN=>""}, {EXIT=>1},
 {ERR=>"$prog: invalid gap width: '1e1'\n"}],
);

@Tests = triple_test \@Tests;

my $save_temps = $ENV{DEBUG};
my $verbose = $ENV{VERBOSE};

my $fail = run_tests ($prog, $prog, \@Tests, $save_temps, $verbose);
exit $fail;
