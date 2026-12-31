#!/usr/bin/perl
# Test "stat --printf".

# Copyright (C) 2005-2026 Free Software Foundation, Inc.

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

(my $ME = $0) =~ s|.*/||;
my $prog = 'stat';

# Turn off localization of executable's output.
@ENV{qw(LANGUAGE LANG LC_ALL)} = ('C') x 3;

my @Tests =
    (
     # test-name, [option, option, ...] {OUT=>"expected-output"}
     #
     ['nl', q!--printf='\n' .!,          {OUT=>"\n"}],
     ['no-nl', "--printf=%n .",          {OUT=>"."}],
     ['pct-and-esc', q!--printf='\0%n\0' .!,    {OUT=>"\0.\0"}],
     ['backslash', q!--printf='\\\\' .!, {OUT=>"\\"}],
     ['nul', q!--printf='\0' .!,         {OUT=>"\0"}],
     # Don't bother testing \v, since Perl doesn't handle it.
     ['bel-etc', q!--printf='\a\b\f\n\r\t' .!, {OUT=>"\a\b\f\n\r\t"}],
     ['octal-1', q!--printf='\012\377' .!,     {OUT=>"\012\377"}],
     ['octal-2', q!--printf='.\012a\377b' .!,  {OUT=>".\012a\377b"}],
     ['hex-1',   q!--printf='\x34\xf' .!,      {OUT=>"\x34\xf"}],
     ['hex-2',   q!--printf='.\x18p\xfq' .!,   {OUT=>".\x18p\x0fq"}],
     ['hex-3',   q!--printf='\x' .!,           {OUT=>'x'},
         {ERR=>"$prog: warning: unrecognized escape '\\x'\n"}],

     # %F needs the file size even when the format omits %s.
     ['type', '--printf=%F', {IN=>'x'}, {OUT=>'regular file'}],
     ['type-empty', '--printf=%F', {IN=>''}, {OUT=>'regular empty file'}],
     # With --format, there *is* a trailing newline.
     ['f-nl', "--format=%n .",          {OUT=>".\n"}],
     ['f-nl2', "--format=%n . .",       {OUT=>".\n.\n"}],
     # An empty format is used, not the default one.
     ['f-empty', "--format='' .",       {OUT=>"\n"}],
     ['f-empty2', "-c '' . .",          {OUT=>"\n\n"}],
     ['f-empty-terse', "-t -c '' .",    {OUT=>"\n"}],
     ['p-empty', "--printf='' .",       {OUT=>""}],
     ['fs-empty', "-f -c '' .",         {OUT=>"\n"}],

     ['end-pct', "--printf=% .",       {OUT=>"%"}],
     ['pct-pct', "--printf=%% .",      {OUT=>"%"}],
     ['end-bs',  "--printf='\\' .",    {OUT=>'\\'},
         {ERR=>"$prog: warning: backslash at end of format\n"}],

     ['err-1', "--printf=%9% .",       {EXIT => 1},
         {ERR=>"$prog: '%9%': invalid directive\n"}],
     ['err-2', "--printf=%9 .",        {EXIT => 1},
         {ERR=>"$prog: '%9': invalid directive\n"}],

     # The format is interpreted as it is printed, so whatever precedes an
     # invalid directive is output before the diagnostic.
     ['err-3', "--printf=a%9 .",       {OUT=>"a"}, {EXIT => 1},
         {ERR=>"$prog: '%9': invalid directive\n"}],
     ['err-4', "--printf=a%9% .",      {OUT=>"a"}, {EXIT => 1},
         {ERR=>"$prog: '%9%': invalid directive\n"}],
     ['err-5', "--printf=%n%9 .",      {OUT=>"."}, {EXIT => 1},
         {ERR=>"$prog: '%9': invalid directive\n"}],
     # and --format adds no trailing newline when it stops early.
     ['err-6', "--format=a%9 .",       {OUT=>"a"}, {EXIT => 1},
         {ERR=>"$prog: '%9': invalid directive\n"}],

     # A width or precision above INT_MAX drops the whole directive.
     (map { ["big-width-$_->[0]", "--printf='A%$_->[1]B' .", {OUT=>"AB"}] }
      (['w', '99999999999999999999s'], ['p', '.99999999999999999999d'],
       ['wp', '99999999999999999999.99999999999999999999s'],
       ['w-int', '2147483648s'], ['p-int', '.2147483648s'],
       ['unknown', '99999999999999999999z'],
       ['Qn', '99999999999999999999Qn'], ['Hd', '99999999999999999999Hd'])),
     ['big-width-pct', "--printf=%99999999999999999999% .", {EXIT => 1},
         {ERR=>"$prog: '%99999999999999999999%': invalid directive\n"}],

     # The last of --printf and --format wins.
     ['format-last', "--printf=X --format=Y .", {OUT=>"Y\n"}],
     ['printf-last', "--format=Y --printf=X .", {OUT=>"X"}],

     # As with printf, an integer conversion with a precision
     # ignores the 0 flag.
     ['zero-prec', '--printf=%08.4s', {IN=>{f=>"hello world\n"}},
      {OUT=>"    0012"}],
     ['zero-no-prec', '--printf=%08s', {IN=>{f=>"hello world\n"}},
      {OUT=>"00000012"}],
     ['zero-prec-0', '--printf=%08.0s', {IN=>{f=>"hello world\n"}},
      {OUT=>"      12"}],
     ['zero-prec-dot', '--printf=%08.s', {IN=>{f=>"hello world\n"}},
      {OUT=>"      12"}],
     ['zero-prec-links', '--printf=%08.4h', {IN=>{f=>"hello world\n"}},
      {OUT=>"    0001"}],
    );

my $save_temps = $ENV{DEBUG};
my $verbose = $ENV{VERBOSE};

my $fail = run_tests ($ME, $prog, \@Tests, $save_temps, $verbose);
exit $fail;
