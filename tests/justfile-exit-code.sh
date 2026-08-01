#!/usr/bin/env bash
# Regression test for the `run` recipe's exit status.
#
# Usage: tests/justfile-exit-code.sh <inputs-dir>
#
# Cases:
#   1. Matching output exits 0.
#   2. Mismatched output exits non-zero. Non-zero is the expected outcome here,
#      so `just`'s own "recipe failed" notice on stderr is noise, not a genuine
#      unexpected failure — this case suppresses stderr rather than treating it
#      as a sign anything went wrong.
#   3. A relative INPUT-DIR with matching output is handled the same as an
#      absolute one (exits 0).
#   4. An INPUT-DIR containing a space, with matching output, exits 0.
#   5. Two matched days where the first mismatches and the second (later, in
#      sort order) matches: exit must still be non-zero. This is the case that
#      actually matters for a 25-day CI job — it pins down that `failed` is
#      tracked across the whole loop rather than reset by a later passing day.
#      A patch that moved `failed=0` inside the loop would pass every other
#      case here while silently masking earlier failures.
#   6. A YEAR/DAY that matches zero solution directories exits non-zero
#      instead of silently reporting success on nothing checked.
#
# Uses 2025/06 (and, for Case 5, 2025/01) as fixtures because neither has
# dependencies and both build fast. The expected output for the matching cases
# is captured from the solution itself, so this tests the test harness rather
# than the correctness of any puzzle answer.

set -euo pipefail

INPUTS_DIR="${1:?usage: $0 <inputs-dir>}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Resolve to absolute before anything below `cd`s elsewhere — a relative
# INPUTS_DIR (e.g. the ".inputs" a CI job clones into) would otherwise be
# read relative to whatever directory a later `cd` left us in.
INPUTS_DIR="$(realpath "$INPUTS_DIR")"
YEAR=2025
DAY=06
DAY2=01

SRC_INPUT="$INPUTS_DIR/$YEAR/$DAY/input.txt"
if [ ! -f "$SRC_INPUT" ]; then
  echo "FAIL: fixture input not found at $SRC_INPUT" >&2
  exit 1
fi

SRC_INPUT2="$INPUTS_DIR/$YEAR/$DAY2/input.txt"
if [ ! -f "$SRC_INPUT2" ]; then
  echo "FAIL: fixture input not found at $SRC_INPUT2" >&2
  exit 1
fi

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK:?}"' EXIT

mkdir -p "$WORK/$YEAR/$DAY"
cp "$SRC_INPUT" "$WORK/$YEAR/$DAY/input.txt"

# Capture the solution's own output as the expected answer, in the same
# "Part N: value" -> "value" shape the recipe compares against.
cd "$REPO_ROOT/$YEAR/$DAY"
cargo run --quiet --release "$SRC_INPUT" \
  | cut -d':' -f2 \
  | sed 's/^[[:space:]]*//' \
  > "$WORK/$YEAR/$DAY/output.txt"
cd "$REPO_ROOT"

# Case 3 reuses this after Case 2 overwrites output.txt with a mismatch.
cp "$WORK/$YEAR/$DAY/output.txt" "$WORK/$YEAR/$DAY/output.txt.expected"

failures=0

# Case 1: matching output must exit 0.
if just run "$WORK" "$YEAR" "$DAY" > /dev/null; then
  echo "PASS: matching output exits 0"
else
  echo "FAIL: matching output exited $?, expected 0" >&2
  failures=1
fi

# Case 2: mismatched output must exit non-zero. Non-zero is the expected outcome
# here, so `just`'s own "recipe failed" notice on stderr is noise, not a genuine
# unexpected failure — suppress it too.
printf 'WRONG\nWRONG\n' > "$WORK/$YEAR/$DAY/output.txt"
if just run "$WORK" "$YEAR" "$DAY" > /dev/null 2>&1; then
  echo "FAIL: mismatched output exited 0, expected non-zero" >&2
  failures=1
else
  echo "PASS: mismatched output exits non-zero"
fi

# Case 3: a relative INPUT-DIR with matching output must also exit 0.
cp "$WORK/$YEAR/$DAY/output.txt.expected" "$WORK/$YEAR/$DAY/output.txt"
REL_WORK="$(realpath --relative-to="$REPO_ROOT" "$WORK")"
if just run "$REL_WORK" "$YEAR" "$DAY" > /dev/null; then
  echo "PASS: relative INPUT-DIR with matching output exits 0"
else
  echo "FAIL: relative INPUT-DIR with matching output exited $?, expected 0" >&2
  failures=1
fi

# Case 4: an INPUT-DIR containing a space with matching output must also exit 0.
SPACE_WORK="$WORK/has space"
mkdir -p "$SPACE_WORK/$YEAR/$DAY"
cp "$WORK/$YEAR/$DAY/input.txt" "$SPACE_WORK/$YEAR/$DAY/input.txt"
cp "$WORK/$YEAR/$DAY/output.txt.expected" "$SPACE_WORK/$YEAR/$DAY/output.txt"
if just run "$SPACE_WORK" "$YEAR" "$DAY" > /dev/null; then
  echo "PASS: INPUT-DIR with a space and matching output exits 0"
else
  echo "FAIL: INPUT-DIR with a space and matching output exited $?, expected 0" >&2
  failures=1
fi

# Case 5: two matched days, sorted first ($DAY2) mismatching and sorted second
# ($DAY) matching, must still exit non-zero. $DAY's output.txt is restored to
# the known-good copy first so this case does not depend on what state Cases
# 2-4 left it in. $DAY2's output is deliberately wrong; it doesn't need a
# captured "correct" answer since the point is that it mismatches.
cp "$WORK/$YEAR/$DAY/output.txt.expected" "$WORK/$YEAR/$DAY/output.txt"
mkdir -p "$WORK/$YEAR/$DAY2"
cp "$SRC_INPUT2" "$WORK/$YEAR/$DAY2/input.txt"
printf 'WRONG\nWRONG\n' > "$WORK/$YEAR/$DAY2/output.txt"
if just run "$WORK" "$YEAR" "0[16]" > /dev/null 2>&1; then
  echo "FAIL: earlier-day mismatch masked by a later matching day, expected non-zero" >&2
  failures=1
else
  echo "PASS: earlier-day mismatch is not masked by a later matching day"
fi

# Case 6: a YEAR/DAY matching zero solution directories must exit non-zero
# rather than silently reporting success on nothing checked. 1999 has no
# directory in this repo at all. Stderr is suppressed for the same reason as
# Case 2: the non-zero exit is expected, so `just`'s own failure notice is
# noise, not a signal.
if just run "$WORK" 1999 > /dev/null 2>&1; then
  echo "FAIL: match-nothing invocation exited 0, expected non-zero" >&2
  failures=1
else
  echo "PASS: match-nothing invocation exits non-zero"
fi

exit "$failures"
