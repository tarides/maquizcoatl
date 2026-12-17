#!/usr/bin/env bash
# Issue #46, step 4: clean check of the probe's VST proof
# (plans/10-tail-call-dispatch.md; adapted from
# lab/10-generated-code/routes/vst/build.sh).
#   BENCH=<bench-workdir> T46_CPUS=<cpus> build.sh OUT
# 1. copies the frozen probe/probe.c and probe/tail.h (sha256 checked),
#    vst/ProbeSpec.v and vst/verif_probe.v into a fresh directory;
# 2. refuses a proof escape (admit, Admitted, Axiom, Parameter, Hypothesis);
# 3. clightgen -normalize probe.c, then rocq compile of every file on the
#    vst switch, each timed;
# 4. Print Assumptions prog_correct: only VST's six standard axioms;
# 5. negative control: the same proof against a copy of probe.c whose
#    STEP goes to pc + 2 must fail.
# Output in OUT, without absolute paths.
set -euo pipefail
: "${BENCH:?}" "${T46_CPUS:?}"
OUT=${1:?out}; mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
. "$BENCH/cache/env.sh"
EXP=$BENCH/exp/10-tail-call-dispatch; L=$EXP/repo/lab/10-tail-call-dispatch
D=$EXP/work/vst-clean; rm -rf "$D"; mkdir -p "$D"; cd "$D"
cp "$L/probe/probe.c" "$L/probe/tail.h" "$L/vst/ProbeSpec.v" "$L/vst/verif_probe.v" .
printf '%s  probe.c\n%s  tail.h\n' \
  4e0efc10c4e6535aba0c03a052b0631e33c9d32f0ec7fc39bfe6eb8732206c31 \
  fd308ef106164825aabeac0f0decf69cfd845a23e59837f215369d1c044803bf | sha256sum -c - > "$OUT/frozen.txt"
if grep -nwE 'admit|Admitted|Axiom|Parameter|Hypothesis' ProbeSpec.v verif_probe.v; then
  echo "proof escape: refused"; exit 1
fi
printf 'Require Import VST.floyd.proofauto.\nRequire Import S.verif_probe.\nPrint Assumptions prog_correct.\n' > Axioms.v
X="taskset -c $T46_CPUS opam exec --switch vst --"
red() { sed -e "s|$BENCH|<bench-workdir>|g" -e "s|$HOME|~|g"; }
{
  set +e; echo "== versions"; opam exec --switch vst -- rocq --version | head -1
  opam exec --switch vst -- clightgen -version | head -1
  echo "VST $(cat "$(opam exec --switch vst -- coqc -where)/user-contrib/VST/VERSION")"
  t0=$(date +%s%N); $X clightgen -normalize probe.c; t1=$(date +%s%N)
  echo "== clightgen $(( (t1 - t0) / 1000000 )) ms"
  for f in probe ProbeSpec verif_probe Axioms; do
    t0=$(date +%s%N); $X rocq compile -R . S "$f.v" > "$f.out" 2>&1; st=$?; t1=$(date +%s%N)
    echo "== $f.v status $st $(( (t1 - t0) / 1000000 )) ms"
    grep -v -E 'Warning|deprecated|From Coq|hint-db|^\[|characters 0-35' "$f.out" || true
  done
} 2>&1 | red | tee "$OUT/build.log"
grep -q '^== verif_probe.v status 0' "$OUT/build.log" || { echo "proof failed" | tee -a "$OUT/build.log"; exit 1; }
allowed='ClassicalDedekindReals.sig_not_dec|ClassicalDedekindReals.sig_forall_dec|prop_ext|functional_extensionality_dep|Classical_Prop.classic|Ensembles.Extensionality_Ensembles'
if grep -E '^[^[:space:]:]+ *:' Axioms.out | grep -vE '^(Axioms|Warning):' | grep -vE "^($allowed) *:"; then
  echo "an assumption beyond VST's axioms" | tee -a "$OUT/build.log"; exit 1
fi
echo "assumptions: VST's standard axioms only" | tee -a "$OUT/build.log"
grep -E '^[^[:space:]:]+ *:' Axioms.out | grep -vE '^(Axioms|Warning):' | cut -d: -f1 | sed 's/ *$//' > "$OUT/axioms.txt"

# negative control
N=$EXP/work/vst-negative; rm -rf "$N"; mkdir -p "$N"; cd "$N"
cp "$D/tail.h" "$D/ProbeSpec.v" "$D/verif_probe.v" .
sed 's/  pc = pc + 1;/  pc = pc + 2;/' "$D/probe.c" > probe.c
grep -c 'pc = pc + 2;' probe.c > /dev/null
{
  set +e
  $X clightgen -normalize probe.c && $X rocq compile -R . S probe.v && $X rocq compile -R . S ProbeSpec.v
  $X rocq compile -R . S verif_probe.v > verif_probe.out 2>&1; st=$?
  echo "== negative control (STEP to pc + 2): verif_probe.v status $st"
  grep -m1 -B1 -A3 'Error' verif_probe.out
} 2>&1 | red | tee "$OUT/negative.log"
grep -q 'status 0$' "$OUT/negative.log" && { echo "negative control passed: the proof does not discriminate" | tee -a "$OUT/negative.log"; exit 1; }
echo "negative control fails as required" | tee -a "$OUT/negative.log"
