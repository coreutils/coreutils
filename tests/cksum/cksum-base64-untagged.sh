#!/bin/sh
# Test that cksum can guess the digest length from base64 checksums.

# Copyright (C) 2025-2026 Free Software Foundation, Inc.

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
print_ver_ cksum

echo 'test input' > inp
echo 'inp: OK' > expout
echo 'cksum: truncated: no properly formatted checksum lines found' > experr

for algorithm in sha2 sha3; do
  for length in 224 256 384 512; do
    # Create files with base64 checksums in the untagged format.
    cksum -a $algorithm --length $length --base64 --untagged inp \
      > check || fail=1
    # Check that the length can be determined from the base64 checksum.
    cksum -a $algorithm --check check > out || fail=1
    compare expout out || fail=1
    # Check that only valid lengths are supported.
    sed 's|[a-zA-Z0-9+/=]  inp$|  inp|g' check > truncated || fail=1
    returns_ 1 cksum -a $algorithm --check truncated 2> err || fail=1
    compare experr err || fail=1
  done
done

for length in 8 216 224 232 248 256 264 376 384 392 504 512; do
  # Create files with base64 checksums in the untagged format.
  cksum -a blake2b --length $length --base64 --untagged inp \
    > check || fail=1
  # Check that the length can be determined from the base64 checksum.
  cksum -a blake2b --check check > out || fail=1
  compare expout out || fail=1
done

# Hex and base64 lengths coincide for 16- and 32-bit digests.
# These inputs also produce base64 digests with only hex digits before
# the padding: "26" at 16 bits gives f20=, "1027" at 32 bits gives c3ADDA==.
for text in 26 1027; do
  for length in 16 32; do
    for encoding in '' --base64; do
      for format in --tag --untagged; do
        printf %s "$text" > inp || framework_failure_
        cksum -a blake2b -l $length $encoding $format inp > check || fail=1
        cksum -a blake2b --strict --check check > out || fail=1
        compare expout out || fail=1
        # Ensure the selected encoding is also used for comparison.
        echo changed > inp || framework_failure_
        returns_ 1 cksum -a blake2b --status --check check || fail=1
      done
    done
  done
done

# Only cksum reads base64 digests in --check mode.
echo a > a || framework_failure_
echo 'a: OK' > expout || framework_failure_
cksum -a md5 --base64 --untagged a > md5sum.sum &&
cksum -a blake2b --base64 a > b2sum.sum || framework_failure_
for args in '-a md5 md5sum.sum' 'b2sum.sum'; do
  cksum --check $args > out || fail=1
  compare expout out || fail=1
done
# A single space can follow a base64 digest, as with a hex digest.
sed 's/  / /' md5sum.sum > single.sum || framework_failure_
cksum -a md5 --check single.sum > out || fail=1
compare expout out || fail=1
# 64 hex digits are also valid base64 for a 48 byte SHA-384 digest.
cksum -a sha256 --untagged a > sha384sum.sum || framework_failure_
for prog in md5sum b2sum sha384sum; do
  test -x "$abs_top_builddir/src/$prog$EXEEXT" || continue
  returns_ 1 $prog --check < $prog.sum > out 2> err || fail=1
  compare /dev/null out || fail=1
  echo "$prog: 'standard input': no properly formatted checksum lines found" \
    > experr || framework_failure_
  compare experr err || fail=1
done

Exit $fail
