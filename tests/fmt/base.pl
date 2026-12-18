#!/usr/bin/perl
# Basic tests for "fmt".

# Copyright (C) 2001-2026 Free Software Foundation, Inc.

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

my $limits = getlimits ();

(my $program_name = $0) =~ s|.*/||;

my @Tests =
    (
     ['8-bit-pfx', qw (-p 'ç'),
      {IN=> "ça\nçb\n"},
      {OUT=>"ça b\n"}],
     ['wide-1', '-w 32768',
      {ERR => "fmt: invalid width: '32768': $limits->{ERANGE}\n"}, {EXIT => 1}],
     ['wide-2', '-w 2147483647',
      {ERR => "fmt: invalid width: '2147483647': $limits->{ERANGE}\n"},
      {EXIT => 1}],
     ['bad-suffix', '-72x',	{IN=> ''},
      {ERR => "fmt: invalid width: '72x'\n"}, {EXIT => 1}],
     ['no-file', 'no-such-file',
      {ERR => "fmt: cannot open 'no-such-file' for reading:"
       . " No such file or directory\n"}, {EXIT => 1}],
     ['obs-1', '-c -72',
      {ERR => "fmt: invalid option -- 7; -WIDTH is recognized only when it"
       . " is the first\noption; use -w N instead\n"
       . "Try 'fmt --help' for more information.\n" }, {EXIT => 1}],

     # With --prefix=P, do not remove leading space on lines without the prefix.
     ['pfx-1', qw (-p '>'),
      {IN=>  " 1\n  2\n\t3\n\t\t4\n> quoted\n> text\n"},
      {OUT=> " 1\n  2\n\t3\n\t\t4\n> quoted text\n"}],

     # Don't remove prefix from a prefix-only line.
     ['pfx-only', qw (-p '>'),
      {IN=>  ">\n"},
      {OUT=> ">\n"}],

     # With a multi-byte prefix, say, "foo", don't empty a line that
     # starts with a strict prefix (e.g. "fo") of that prefix.
     # With fmt from coreutils-6.7, it would mistakenly output an empty line.
     ['pfx-of-pfx', qw (-p 'foo'),
      {IN=>  "fo\n"},
      {OUT=> "fo\n"}],

     # With --prefix=P, a last line lacking the prefix is copied as is,
     # without adding a missing newline.
     ['pfx-no-nl-1', "-p '#'", {IN=> "x"}, {OUT=> "x"}],
     ['pfx-no-nl-2', "-p '#'", {IN=> "  x"}, {OUT=> "  x"}],
     ['pfx-no-nl-3', "-p '#'", {IN=> "a\nmixed"}, {OUT=> "a\nmixed"}],
     ['pfx-no-nl-4', "-s -p '#'", {IN=> "a\nmixed"}, {OUT=> "a\nmixed"}],
     # A last line with the prefix is reformatted and gets a newline.
     ['pfx-no-nl-5', "-p '#'", {IN=> "# hi"}, {OUT=> "# hi\n"}],
     ['pfx-no-nl-6', "-p '#'", {IN=> "x\n# hi"}, {OUT=> "x\n# hi\n"}],
     ['pfx-no-nl-7', "-p '#'", {IN=> "x\n#"}, {OUT=> "x\n#\n"}],
     # So with several files, that line runs into the next file.
     ['pfx-no-nl-8', "-p '#'",
      {IN=> {f1=> "a\nmixed"}}, {IN=> {f2=> "hello\n"}},
      {OUT=> "a\nmixedhello\n"}],

     # With -t, the indent of a one-line paragraph's continuation lines
     # differs from that of its first line.
     ['tagged-1', '-t -w10', {IN=> "ab cd ef gh ij kl mn\n"},
      {OUT=> "ab cd ef\n   gh ij\n   kl mn\n"}],
     ['tagged-2', '-t -w10', {IN=> "  ab cd ef gh ij kl mn\n"},
      {OUT=> "  ab cd\nef gh ij\nkl mn\n"}],
     ['tagged-3', "-t -w10 -p '#'", {IN=> "#ab cd ef gh ij kl mn\n"},
      {OUT=> "#ab cd\n#ef gh ij\n#kl mn\n"}],
     ['tagged-4', "-t -w12 -p '# '", {IN=> "# ab cd ef gh ij kl mn\n"},
      {OUT=> "# ab cd ef\n#gh ij kl mn\n"}],
     # A second line sets the indent.
     ['tagged-5', '-t -w10', {IN=> "ab cd ef gh\n  ij kl mn op qr\n"},
      {OUT=> "ab cd ef\n  gh ij kl\n  mn op qr\n"}],

     # -0 is a width, not a file name.
     ['width-0', '-0', {IN=> "a b c\n"}, {OUT=> "a\nb\nc\n"}],

     # The blanks between words keep their input width; tabs are
     # expanded at their input column, then output as far as they fit.
     ['tab-1', '-c', {IN=> "hello\nworld\tbye\n"},
      {OUT=> "hello world   bye\n"}],
     ['tab-2', '-c', {IN=> "a\tb\n\tc\td\n"}, {OUT=> "a\tb c\t  d\n"}],
     ['tab-3', '', {IN=> "a\tb\na\tc\n"}, {OUT=> "a\tb a\t  c\n"}],
     ['tab-4', '', {IN=> "a  \t  b\n"}, {OUT=> "a\t  b\n"}],
     # A lone tab that would advance only one column is output as a space.
     ['tab-5', '', {IN=> "aaaaaaaaaaaaa\na \tb\n"},
      {OUT=> "aaaaaaaaaaaaa a       b\n"}],
     ['tab-6', '-w10', {IN=> "aaaaaaa bbbbbbb\tc\n"},
      {OUT=> "aaaaaaa\nbbbbbbb c\n"}],
     ['tab-7', '-u', {IN=> "a\tb\nc\td\n"}, {OUT=> "a b c d\n"}],

     # Carriage returns, vertical tabs and form feeds are kept.
     ['cr-1', '', {IN=> "a b\r\nc d\r\n"}, {OUT=> "a b\r c d\r\n"}],
     ['cr-2', '-s', {IN=> "a b\r\nc d\r\n"}, {OUT=> "a b\r\nc d\r\n"}],
     ['cr-3', '', {IN=> "a\n\r\nb\n"}, {OUT=> "a \r b\n"}],
     ['cr-4', '-w1', {IN=> "a\rb\x0bc\fd e\n"},
      {OUT=> "a\n\rb\n\x0bc\n\fd\ne\n"}],

     # Prefer balanced lines to a last word alone on its line,
     # but a sentence may end mid-line.
     ['balance-1', '-w20',
      {IN=> "The quick brown fox jumps over the lazy dog.\n"},
      {OUT=> "The quick brown\nfox jumps over the\nlazy dog.\n"}],
     ['balance-2', '-w15', {IN=> "one two three four five six seven\n"},
      {OUT=> "one two three\nfour five\nsix seven\n"}],
     ['balance-3', '-w10', {IN=> "aaa bbb ccc ddd eee\n"},
      {OUT=> "aaa\nbbb ccc\nddd eee\n"}],
     ['sentence-1', '',
      {IN=> "The coreutils should be very reliable.  This means that we"
       . " should never panic.  Therefore, you should avoid using unwrap"
       . " and expect in the code.  Sometimes the use of unreachable can"
       . " be justified with a comment.\n"},
      {OUT=> "The coreutils should be very reliable.  This means that we"
       . " should never\npanic.  Therefore, you should avoid using unwrap"
       . " and expect in the code.\nSometimes the use of unreachable can"
       . " be justified with a comment.\n"}],
     # Indentation is compared by column, so tabs and spaces can match.
     ['indent-col-1', '', {IN=> "\talpha\n        beta\n"},
      {OUT=> "\talpha beta\n"}],
     ['indent-col-2', '', {IN=> "        alpha\n\tb\n"},
      {OUT=> "\talpha b\n"}],
     ['indent-col-3', '', {IN=> "  \talpha\n        beta\n"},
      {OUT=> "\talpha beta\n"}],
     ['indent-col-4', '', {IN=> "\talpha\n       beta\n"},
      {OUT=> "\talpha\n       beta\n"}],
     ['indent-col-5', '-c', {IN=> "alpha\n\tbeta\n        gamma\n"},
      {OUT=> "alpha beta gamma\n"}],
     ['indent-col-6', '-t', {IN=> "\talpha\n        beta\n"},
      {OUT=> "\talpha\n\tbeta\n"}],
     ['indent-col-7', '-s', {IN=> "        alpha\n\tbeta\n"},
      {OUT=> "\talpha\n\tbeta\n"}],
     ['indent-col-8', '-p ">"', {IN=> "\t> one\n        > two\n"},
      {OUT=> "\t> one two\n"}],
     ['indent-col-9', '-p ">"', {IN=> ">       a\n>\tb\n"},
      {OUT=> ">\ta b\n"}],
);

my $save_temps = $ENV{DEBUG};
my $verbose = $ENV{VERBOSE};
my $prog = 'fmt';
my $fail = run_tests ($program_name, $prog, \@Tests, $save_temps, $verbose);
exit $fail;
