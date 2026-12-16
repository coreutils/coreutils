#!/bin/sh
# Validate cksum --check dynamic operation

# Copyright (C) 2021-2026 Free Software Foundation, Inc.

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
print_ver_ cksum shuf
uses_strace_

shuf -i 1-10 > input || framework_failure_

# Detect GNU and BSD reversed formats independently for each checksum file.
cksum -a sha256 --untagged input > standard.sum || framework_failure_
sed 's/  input$/ input/' standard.sum > reversed.sum || framework_failure_
cksum -a sha256 --strict --check standard.sum reversed.sum || fail=1
cksum -a sha256 --strict --check reversed.sum standard.sum || fail=1

for args in '-a sha2 -l 384' '-a blake2b' '-a blake2b -l 384' '-a sm3'; do
  cksum $args 'input' >> CHECKSUMS || fail=1
done
cksum --strict --check CHECKSUMS || fail=1

# We don't output but do support SHA2-### tagged format.
# Also ensure we check both formats with and without -a specified.
cksum -a sha2 -l 384 input > sha384-tag.sum || framework_failure_
sed 's/^SHA/SHA2-/' sha384-tag.sum > sha2-tag.sum || framework_failure_
for file in sha384-tag.sum sha2-tag.sum; do
  for spec in '' '-a sha2'; do
    cksum --check $spec $file || fail=1
  done
done

# Ensure -a sha2 checks all lines in a file with mixed SHA2 lengths.
# coreutils-9.9 to 9.12 only checked lines with the first tagged length.
cksum -a sha2 -l 224 input > sha2-mixed.sum &&
cksum -a sha2 -l 512 input >> sha2-mixed.sum &&
cksum -a sha2 -l 256 --untagged input >> sha2-mixed.sum &&
cksum -a sha2 -l 384 input >> sha2-mixed.sum || framework_failure_
cksum -a sha2 --strict --check sha2-mixed.sum || fail=1
# A mismatch in a line of a different length than the first must be detected
cksum -a sha2 -l 224 input > sha2-mixed-bad.sum &&
echo "SHA512 (input) = $(printf '%0128d' 0)" >> sha2-mixed-bad.sum \
  || framework_failure_
returns_ 1 cksum -a sha2 --check sha2-mixed-bad.sum > out 2>&1 || fail=1
grep 'input: FAILED' out || fail=1

# Ensure invalid length is handled appropriately
# coreutils-9.8 had undefined behavior with the following:
printf '%s\n' 'SHA2-128 (/dev/null) = 38b060a751ac96384cd9327eb1b1e36a' \
  > sha2-bad-length.sum || framework_failure_
returns_ 1 cksum --check sha2-bad-length.sum 2>err || fail=1
echo 'cksum: sha2-bad-length.sum: no properly formatted checksum lines found' \
  > experr || framework_failure_
compare experr err || fail=1

# Ensure a length is only accepted for length adjustable algorithms.
# coreutils 9.0 - 9.12 inclusive only compared LENGTH bits of the digest,
# and then ignored any following full length untagged checksums.
for algo in md5 sha1 sha224 sha256 sha384 sha512 sm3; do
  cksum -a $algo input | sed 's/ (/-8 (/; s/\( = ..\).*/\1/' > trunc.sum \
    || framework_failure_
  for spec in '' "-a $algo"; do
    returns_ 1 cksum --check $spec trunc.sum 2>err || fail=1
    echo 'cksum: trunc.sum: no properly formatted checksum lines found' \
      > experr || framework_failure_
    compare experr err || fail=1
  done
  cksum -a $algo --untagged input >> trunc.sum || framework_failure_
  cksum --check -a $algo trunc.sum 2>err || fail=1
  echo 'cksum: WARNING: 1 line is improperly formatted' \
    > experr || framework_failure_
  compare experr err || fail=1
done

# Ensure base64 in untagged format that matches tags is supported
# From coreutils 9.2 - 9.8 inclusive this was not supported
echo 'SHA1+++++++++++++++++++++++=  /dev/null' > tag-prefix.sum \
  || framework_failure_
returns_ 1 cksum --check -a sha1 tag-prefix.sum 2>err || fail=1
echo 'cksum: WARNING: 1 computed checksum did NOT match' \
  > experr || framework_failure_
compare experr err || fail=1

# Ensure leading whitespace and \ ignored
sed 's/^/ \\/' CHECKSUMS | cksum --strict -c || fail=1

# Ensure file names with " (=" supported.
awkward_file='abc (f) = abc'
touch "$awkward_file" || framework_failure_
cksum -a sha1 "$awkward_file" > tag-awkward.sum || framework_failure_
cksum --check tag-awkward.sum || fail=1

# Round-trip a name containing backslash, newline and a non-UTF-8 byte.
awkward_file=$(printf 'a\\b\n\377')
if touch "$awkward_file"; then
  for algo in sha256 blake2b; do
    for format in --tag --untagged; do
      printf 'contents\n' > "$awkward_file" || framework_failure_
      cksum -a $algo $format "$awkward_file" > escaped.sum || fail=1
      cksum -a $algo --strict --check escaped.sum || fail=1
      printf 'changed\n' > "$awkward_file" || framework_failure_
      returns_ 1 cksum -a $algo --status --check escaped.sum || fail=1
    done
  done
fi

# Check common signed checksums format works in non strict mode
cat >> signed_CHECKSUMS <<\EOF
-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA384

# ignored comment
EOF
cat CHECKSUMS >> signed_CHECKSUMS
cat >> signed_CHECKSUMS <<\EOF
-----BEGIN PGP SIGNATURE-----

# Note base64 doesn't have ambiguous delimiters in its charset
SHA384+BCAAdFiEEjFummQvbJuGfKhqAEWGuaUVxmjkFAmCDId0ACgkQEWGuaUVx
BLAKE2b/00001EuON62pTEnqrJ5lav61QxRByiuDp/6VODrRL2JWM6Stxu1Myws=
=AWU7
-----END PGP SIGNATURE-----
EOF
cksum --check signed_CHECKSUMS || fail=1

# Can check individual digests in a mixed file
cksum --check -a sm3 CHECKSUMS || fail=1

# Checks against older (non hex) checksum formats not supported
returns_ 1 cksum -a crc -c CHECKSUMS || fail=1
cksum -a crc 'input' > CHECKSUMS.crc || fail=1
returns_ 1 cksum -c CHECKSUMS.crc || fail=1

# Test --status
cksum --status --check CHECKSUMS >out 2>&1 || fail=1
# Should be empty
compare /dev/null out || fail=1

# Add a comment. No errors
echo '# Very important comment' >> CHECKSUMS
cksum --status --check CHECKSUMS >out 2>&1 || fail=1

# Check for the error mgmt
echo 'invalid line' >> CHECKSUMS
# Exit code is 0 in this case
cksum --check CHECKSUMS >out 2>&1 || fail=1
grep '1 line is improperly formatted' out || fail=1
# But not with --strict
cksum --strict --check CHECKSUMS >out 2>&1 && fail=1
grep '1 line is improperly formatted' out || fail=1
echo "invalid line" >> CHECKSUMS
# plurality checks
cksum --strict --check CHECKSUMS >out 2>&1 && fail=1
grep '2 lines are improperly formatted' out || fail=1

# Inject an incorrect checksum
invalid_sum='aaaaaaaaaaaaaaaaaaaaaaaaaaaaafdb57c725157cb40b5aee8d937b8351477e'
echo "SM3 (input) = $invalid_sum" >> CHECKSUMS
cksum --check CHECKSUMS >out 2>&1 && fail=1
# with --strict (won't change the result)
grep '1 computed checksum did NOT match' out || fail=1
grep 'input: FAILED' out || fail=1
cksum --check --strict CHECKSUMS >out 2>&1 && fail=1

# With a non existing file
echo "SM3 (input2) = $invalid_sum" >> CHECKSUMS2
cksum --check CHECKSUMS2 >out 2>&1 && fail=1
grep 'input2: FAILED open or read' out || fail=1
grep '1 listed file could not be read' out || fail=1
# with --strict (won't change the result)
cksum --check --strict CHECKSUMS2 >out 2>&1 && fail=1

# With errors
cksum --status --check CHECKSUMS >out 2>&1 && fail=1
compare /dev/null out || fail=1

# Test --warn
echo "BLAKE2b (missing-file) = $invalid_sum" >> CHECKSUMS
cksum --warn --check CHECKSUMS > out 2>&1
# check that the incorrect lines are correctly reported with --warn
grep 'CHECKSUMS: 6: improperly formatted SM3 checksum line' out || fail=1
grep 'CHECKSUMS: 9: improperly formatted BLAKE2b checksum line' out || fail=1

# Test --ignore-missing

echo "SM3 (nonexistent) = $invalid_sum" >> CHECKSUMS-missing
# we have output on both stdout and stderr
cksum --check CHECKSUMS-missing > stdout 2> stderr && fail=1
grep 'nonexistent: FAILED open or read' stdout || fail=1
grep 'nonexistent: No such file or directory' stderr || fail=1
grep '1 listed file could not be read' stderr || fail=1

cksum --ignore-missing --check CHECKSUMS-missing  > stdout 2> stderr && fail=1
# We should not get these errors
grep 'nonexistent: No such file or directory' stdout && fail=1
grep 'nonexistent: FAILED open or read' stdout && fail=1
grep 'CHECKSUMS-missing: no file was verified' stderr || fail=1

# Combination of --status and --warn
cksum --status --warn --check CHECKSUMS > out 2>&1 && fail=1

grep 'CHECKSUMS: 9: improperly formatted BLAKE2b checksum line' out || fail=1
grep 'WARNING: 3 lines are improperly formatted' out || fail=1
grep 'WARNING: 1 computed checksum did NOT match' out || fail=1

# The order matters. --status will hide the results
cksum --warn --status --check CHECKSUMS > out 2>&1 && fail=1
grep 'CHECKSUMS: 8: improperly formatted BLAKE2b checksum line' out && fail=1
grep 'WARNING: 3 lines are improperly formatted' out && fail=1
grep 'WARNING: 1 computed checksum did NOT match' out && fail=1

# Combination of --status and --ignore-missing
cksum --status --ignore-missing --check CHECKSUMS > out 2>&1 && fail=1
# should be empty
compare /dev/null out || fail=1

# Combination of all three
cksum --status --warn --ignore-missing --check \
      CHECKSUMS-missing > out 2>&1 && fail=1
# Not empty
test -s out || fail=1
grep 'CHECKSUMS-missing: no file was verified' out || fail=1
grep 'nonexistent: No such file or directory' stdout && fail=1

# Check with several files
# When the files don't exist
cksum --check non-existing-1 non-existing-2 > out 2>&1 && fail=1
grep 'non-existing-1: No such file or directory' out || fail=1
grep 'non-existing-2: No such file or directory' out || fail=1

# When the files are empty
touch empty-1 empty-2 || framework_failure_
cksum --check empty-1 empty-2 > out 2>&1 && fail=1
grep 'empty-1: no properly formatted checksum lines found' out || fail=1
grep 'empty-2: no properly formatted checksum lines found' out || fail=1


# Disallow --tag --check, with appropriate error
returns_ 1 cksum --tag --check /dev/null 2> err
grep 'the --tag option is meaningless when verifying checksums' err || fail=1
# Allow --untagged --check, to better support
# an emulation wrapper for legacy *sum utils.
cksum -a md5 /dev/null | cksum --untagged --check || fail=1

# Ensure I/O errors handled appropriately
if strace -o /dev/null -P _ -e /read,splice -e fault=all:error=EIO true; then
  touch ok eio || framework_failure_
  cksum -a md5 eio ok > check.md5 || fail=1
  # Test one of the files being checked returns EIO
  returns_ 1 strace -o /dev/null -P eio -e /read,splice -e fault=all:error=EIO \
   cksum --check check.md5 2>err >out || fail=1

  printf '%s\n' 'eio: FAILED open or read' 'ok: OK' >exp || framework_failure_
  compare exp out || fail=1

  # Generate the expected error using cat:
  strace -o /dev/null -P eio -e /read,splice -e fault=all:error=EIO \
    cat eio 2> exp.t
  sed 's/cat/cksum/' < exp.t > exp && grep eio: exp && echo \
   'cksum: WARNING: 1 listed file could not be read' >>exp || framework_failure_
  compare exp err || fail=1
fi

# A tagged line with a valid algorithm but a digest of the wrong
# (truncated) length must be flagged as improperly formatted, not
# reported as a checksum mismatch (FAILED).
touch ff1 ff2 ff3 || framework_failure_
cksum -a sha256 ff1 ff2 ff3 > trunc.sum || fail=1
# Truncate the digest of the last two lines by one hex character.
sed '2,3 s/.$//' trunc.sum > trunc-bad.sum || framework_failure_
cksum --check trunc-bad.sum > out 2> err || fail=1
grep 'ff1: OK' out || fail=1
grep 'FAILED' out && fail=1
grep 'WARNING: 2 lines are improperly formatted' err || fail=1
# With --warn the offending lines are reported individually.
cksum --warn --check trunc-bad.sum > out 2> err || fail=1
grep 'trunc-bad.sum: 2: improperly formatted SHA256 checksum line' err || fail=1
grep 'trunc-bad.sum: 3: improperly formatted SHA256 checksum line' err || fail=1
# With --strict a malformed line makes the exit status non-zero.
returns_ 1 cksum --strict --check trunc-bad.sum > out 2> err || fail=1

# Ensure a read error on one checksum list doesn't stop checking the others.
if ! cat . >/dev/null 2>&1; then
  touch empty-f || framework_failure_
  cksum -a md5 --untagged empty-f > sums || framework_failure_
  returns_ 1 cksum -a md5 --check . sums > out 2> err || fail=1
  echo 'empty-f: OK' > exp || framework_failure_
  compare exp out || fail=1
  echo 'cksum: .: read error' > experr || framework_failure_
  compare experr err || fail=1
  # A read error on a list from stdin names 'standard input'.
  returns_ 1 cksum -a md5 --check < . > out 2> err || fail=1
  compare /dev/null out || fail=1
  echo "cksum: 'standard input': read error" > experr || framework_failure_
  compare experr err || fail=1
fi

# A tagged line with a malformed length suffix is improperly formatted,
# even though each digest is correct for the empty file.
touch empty || framework_failure_
b2=786a02f742015903c6c6fd852552d272912f4740e15847618a86e217f71f5419\
d25e1031afee585313896444934eb04b903a685b1448b755d56f701afe9be2ce
s3=a7ffc6f8bf1ed76651c14756a061d662f580ff4de43b49fa82d80a4b80f8434a
for line in "MD5-abc (empty) = d41d8cd98f00b204e9800998ecf8427e" \
            "BLAKE2b-08 (empty) = 2e" \
            "BLAKE2b-0 (empty) = $b2" \
            "SHA3-+256 (empty) = $s3"; do
  algo=${line%%-*}
  echo "$line" > sums || framework_failure_
  returns_ 1 cksum --warn --check sums > out 2> err || fail=1
  compare /dev/null out || fail=1
  cat <<EOF > experr || framework_failure_
cksum: sums: 1: improperly formatted $algo checksum line
cksum: sums: no properly formatted checksum lines found
EOF
  compare experr err || fail=1
done

# A list read from stdin is named 'standard input' in --warn messages,
# and a line naming '-' there is improperly formatted, though it still
# sets the line format.  From a file, '-' reads stdin.
echo a > a || framework_failure_
d=60b725f10c9c85c70d97880dfe8191b3
printf 'MD5 (-) = %s\nMD5 (a) = %s\n' $d $d |
  cksum --warn --check - > out 2> err || fail=1
echo 'a: OK' > exp || framework_failure_
compare exp out || fail=1
cat <<\EOF > experr || framework_failure_
cksum: 'standard input': 1: improperly formatted MD5 checksum line
cksum: WARNING: 1 line is improperly formatted
EOF
compare experr err || fail=1
printf '%s  -\n%s a\n' $d $d |
  returns_ 1 cksum -a md5 --check > out 2> err || fail=1
compare /dev/null out || fail=1
echo "cksum: 'standard input': no properly formatted checksum lines found" \
  > experr || framework_failure_
compare experr err || fail=1
echo x | returns_ 1 cksum -a md5 --warn --check > out 2> err || fail=1
compare /dev/null out || fail=1
cat <<\EOF > experr || framework_failure_
cksum: 'standard input': 1: improperly formatted MD5 checksum line
cksum: 'standard input': no properly formatted checksum lines found
EOF
compare experr err || fail=1
printf '%s  -\n' $d > dash.sum || framework_failure_
cksum -a md5 --check dash.sum < a > out || fail=1
echo '-: OK' > exp || framework_failure_
compare exp out || fail=1

Exit $fail
