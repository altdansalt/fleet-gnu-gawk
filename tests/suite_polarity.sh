#!/bin/sh
set -eu

if [ "$#" -ne 3 ]; then
  echo "usage: $0 RUNNER MAKETESTS TEST_AWK" >&2
  exit 2
fi

runner=$1
maketests=$2
test_awk=$3

case "$runner" in
  /*) ;;
  *) runner=$PWD/$runner ;;
esac

if "$runner" /bin/true "$maketests" "$test_awk" > "$TEST_TMPDIR/polarity.out" 2>&1; then
  echo "suite runner unexpectedly passed with /bin/true as gawk" >&2
  cat "$TEST_TMPDIR/polarity.out" >&2
  exit 1
fi

grep -q "FAIL:" "$TEST_TMPDIR/polarity.out"
