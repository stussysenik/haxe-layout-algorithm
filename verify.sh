#!/bin/sh
# Cumulative gate. One line per subsystem; each subsystem owns its own script
# and its own numbers.
set -eu
cd "$(dirname "$0")"
PASS=1

echo "========================================"
echo " Space verify.sh — cumulative"
echo "========================================"
echo

if [ -f space/verify_space.sh ]; then
  sh space/verify_space.sh || PASS=0
  echo
fi

echo "========================================"
if [ "$PASS" -eq 1 ]; then
  echo "ALL GATES PASSED"
else
  echo "SOME GATES FAILED"
  exit 1
fi
