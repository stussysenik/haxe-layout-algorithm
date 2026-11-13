#!/bin/sh
# The space subsystem gate. Every check prints a number; none passes because a
# string exists. Run from anywhere.
#
#   SPACE_SKIP_CPP=1   skip the cpp leg of the parity check (prints NOT PROVEN)
set -eu
cd "$(dirname "$0")/.."
ROOT=$(pwd)
PASS=1

echo "========================================"
echo " verify_space.sh — space subsystem gate"
echo "========================================"
echo

# --- 1..5 — schema, graph, families, derivation, recovery -------------------
haxe build.hxml --run space.Gate --all || PASS=0
echo

# --- 6 — byte parity across targets ----------------------------------------
# Parent D76: Int wraps on cpp and promotes to a double on js. Every number the
# spec names is asserted identical on all three, or the arithmetic law is not
# holding and the derived systems are target artefacts.
echo "--- [6] target parity ---"
mkdir -p bin
haxe build.hxml --run space.Gate --digest > bin/digest-interp.txt
haxe build.hxml --main space.Gate --js bin/space.js
node bin/space.js --digest > bin/digest-js.txt
if diff -q bin/digest-interp.txt bin/digest-js.txt > /dev/null; then
  echo "parity interp=js $(wc -l < bin/digest-interp.txt | tr -d ' ') lines"
else
  echo "parity interp!=js"; diff bin/digest-interp.txt bin/digest-js.txt | head -20; PASS=0
fi
if [ "${SPACE_SKIP_CPP:-0}" = "1" ]; then
  echo "NOT PROVEN: cpp parity (SPACE_SKIP_CPP=1)"
else
  haxe build.hxml --main space.Gate --cpp bin/cpp > /dev/null
  ./bin/cpp/Gate --digest > bin/digest-cpp.txt
  if diff -q bin/digest-interp.txt bin/digest-cpp.txt > /dev/null; then
    echo "parity interp=cpp $(wc -l < bin/digest-cpp.txt | tr -d ' ') lines"
  else
    echo "parity interp!=cpp"; diff bin/digest-interp.txt bin/digest-cpp.txt | head -20; PASS=0
  fi
fi
echo

# --- 7 — the registry is a loadable ----------------------------------------
# Drop the last family. The derived system must change and the deriver's source
# must not: a family is data the deriver reads, never a branch inside it.
echo "--- [7] registry mutation ---"
T=$(mktemp -d)
cp -R build.hxml space "$T/"
sed '/space.fams.Axis.def()/d; s/space.fams.Hold.def(),/space.fams.Hold.def()/' \
  "$T/space/Fam.hx" > "$T/space/Fam.hx.tmp" && mv "$T/space/Fam.hx.tmp" "$T/space/Fam.hx"
(cd "$T" && haxe build.hxml --run space.Gate --digest > digest-5fam.txt 2>/dev/null) || true
BEFORE=$(shasum "$ROOT/space/Derive.hx" | cut -d' ' -f1)
AFTER=$(shasum "$T/space/Derive.hx" | cut -d' ' -f1)
if [ "$BEFORE" != "$AFTER" ]; then
  echo "registry: the deriver's source changed"; PASS=0
elif diff -q bin/digest-interp.txt "$T/digest-5fam.txt" > /dev/null 2>&1; then
  echo "registry: dropping a family changed nothing"; PASS=0
else
  D=$(diff bin/digest-interp.txt "$T/digest-5fam.txt" | grep -c '^[<>]' || true)
  echo "registry 6->5 families: $D lines of the derived systems moved, Derive.hx byte-identical"
fi
rm -rf "$T"
echo

# --- 8 — falsification: six named checks, six red runs ----------------------
# A gate that cannot go red is a decoration. Each breakage is applied to a copy
# of the tree, and the run is expected to fail by name.
echo "--- [8] falsification ---"
RED=0
try() {
  T=$(mktemp -d)
  cp -R build.hxml space "$T/"
  (cd "$T" && sh -c "$2")
  if (cd "$T" && haxe build.hxml --run space.Gate --all > out.txt 2>&1); then
    echo "  $1 — NOT CAUGHT"
    PASS=0
  else
    echo "  $1 — red, $(sed -n 's/^GATE FAIL //p' "$T/out.txt" | head -1) check(s) failed"
    RED=$((RED + 1))
  fi
  rm -rf "$T"
}
sub() { echo "sed '$2' $1 > t && mv t $1"; }

try canon    'printf " " >> space/corpus/axis-oblique.json'
try role     "$(sub space/corpus/axis-oblique.json 's/\"RMark\"/\"RNope\"/')"
try order    "$(sub space/Graph.hx 's/haxe.ds.ArraySort.sort(out, Lex.strCmp);//')"
try residual "$(sub space/fams/Align.hx 's/Graph.abs(pred - 2 \* pt)/pred - 2 * pt/')"
try registry "$(sub space/Fam.hx '/space.fams.Axis.def()/d; s/space.fams.Hold.def(),/space.fams.Hold.def()/')"
try recovery "$(sub space/tests/Author.hx 's/count: 7, param: 300/count: 7, param: 301/')"

echo "falsified $RED/6"
[ "$RED" -eq 6 ] || PASS=0
echo

echo "========================================"
if [ "$PASS" -eq 1 ]; then
  echo "SPACE GATE PASS"
else
  echo "SPACE GATE FAIL"
  exit 1
fi
