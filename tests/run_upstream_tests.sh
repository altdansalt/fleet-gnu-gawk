#!/bin/sh
set -eu

if [ "$#" -lt 3 ]; then
  echo "usage: $0 GAWK MAKETESTS TEST_AWK..." >&2
  exit 2
fi

gawk_bin=$1
maketests=$2
shift 2

case "$gawk_bin" in
  /*) ;;
  *) gawk_bin=$PWD/$gawk_bin ;;
esac
case "$maketests" in
  /*) ;;
  *) maketests=$PWD/$maketests ;;
esac

srcroot=${maketests%/test/Maketests}
if [ "$srcroot" = "$maketests" ] || [ ! -d "$srcroot/test" ]; then
  echo "could not determine upstream source root from Maketests anchor" >&2
  exit 2
fi

passed=0
failed=0

mkdir -p "$TEST_TMPDIR/home"

for test_awk in "$@"; do
  case "$test_awk" in
    /*) ;;
    *) test_awk=$PWD/$test_awk ;;
  esac

  name=${test_awk##*/}
  name=${name%.awk}
  testdir=$srcroot/test
  ok=$testdir/$name.ok
  in=$testdir/$name.in

  if [ ! -f "$ok" ]; then
    echo "missing upstream expectation for $name" >&2
    failed=$((failed + 1))
    continue
  fi

  workdir=$(mktemp -d "$TEST_TMPDIR/gawk-test.XXXXXX")
  out=$workdir/_$name

  if (
    cd "$workdir"
    if [ -f "$in" ]; then
      env -i \
        PATH=/usr/bin:/bin \
        HOME="$TEST_TMPDIR/home" \
        TMPDIR="$TEST_TMPDIR" \
        LC_ALL=C \
        AWKPATH="$testdir" \
        GAWK_NO_MPFR_WARN=1 \
        "$gawk_bin" -f "$name.awk" < "$in" > "$out" 2>&1 || echo "EXIT CODE: $?" >> "$out"
    else
      env -i \
        PATH=/usr/bin:/bin \
        HOME="$TEST_TMPDIR/home" \
        TMPDIR="$TEST_TMPDIR" \
        LC_ALL=C \
        AWKPATH="$testdir" \
        GAWK_NO_MPFR_WARN=1 \
        "$gawk_bin" -f "$name.awk" > "$out" 2>&1 || echo "EXIT CODE: $?" >> "$out"
    fi
    cmp "$ok" "$out"
  ); then
    echo "PASS: $name"
    passed=$((passed + 1))
  else
    echo "FAIL: $name" >&2
    echo "--- expected: $ok" >&2
    echo "--- actual: $out" >&2
    diff -u "$ok" "$out" >&2 || true
    failed=$((failed + 1))
  fi
done

echo "TOTAL: $((passed + failed)) PASS: $passed FAIL: $failed"
if [ "$passed" -eq 0 ]; then
  echo "zero tests passed: nothing verified is not a pass" >&2
  exit 1
fi
test "$failed" -eq 0
