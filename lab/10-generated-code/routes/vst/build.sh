#!/usr/bin/env bash
# Experiment #10, P2, VST pilot: clean check of vm/vm.c against vm_post_slice.
#   BENCH=<bench-workdir> E10_CPUS=<cpus> routes/vst/build.sh OUT
# 1. copies experiment #9's Syntax.v and Vm.v (from origin/main), vm/rocq/Spec.v,
#    routes/vst/VmFacts.v and verif_vm.v, and the frozen vm/vm.c (sha256 checked)
#    into a fresh directory;
# 2. refuses a proof escape (admit, Admitted, Axiom, Parameter, Hypothesis);
# 3. clightgen -normalize vm.c, then rocq compile of every file on the vst
#    switch (VST 2.17, CompCert 3.18, Rocq 9.2.0), each timed;
# 4. Print Assumptions body_vm_match: only VST's six standard axioms may appear.
# Output in OUT, without absolute paths.
set -euo pipefail
: "${BENCH:?}" "${E10_CPUS:?}"
OUT=${1:?out}; mkdir -p "$OUT"
. "$BENCH/cache/env.sh"
EXP=$BENCH/exp/10-generated-code; R=$EXP/repo; L=${E10_LAB:-$R/lab/10-generated-code}
D=$EXP/m2work/vst-clean; rm -rf "$D"; mkdir -p "$D"; cd "$D"
FROZEN=50c1f3cc4ed43e09b11dc03d167936a4dfe09bbf1ed206d58055718ca31927a9
for f in Syntax Vm; do git -C "$R" show "origin/main:lab/09-representative-proof/rocq/$f.v" > "$f.v"; done
cp "$L/vm/rocq/Spec.v" "$L/routes/vst/VmFacts.v" "$L/routes/vst/verif_vm.v" "$L/vm/vm.c" "$L/vm/vm.h" .
echo "$FROZEN  vm.c" | sha256sum -c - > "$OUT/frozen.txt"
if grep -nwE 'admit|Admitted|Axiom|Parameter|Hypothesis' VmFacts.v verif_vm.v Spec.v; then
  echo "proof escape: refused"; exit 1
fi
printf 'Require Import VST.floyd.proofauto.\nRequire Import S.verif_vm.\nPrint Assumptions body_vm_match.\n' > Axioms.v
X="taskset -c $E10_CPUS opam exec --switch vst --"
{
  set +e; echo "== versions"; opam exec --switch vst -- rocq --version | head -1
  opam exec --switch vst -- clightgen -version | head -1
  echo "VST $(cat "$(opam exec --switch vst -- coqc -where)/user-contrib/VST/VERSION")"
  t0=$(date +%s%N); $X clightgen -normalize vm.c; t1=$(date +%s%N)
  echo "== clightgen $(( (t1 - t0) / 1000000 )) ms"
  for f in Syntax Vm Spec vm VmFacts verif_vm Axioms; do
    t0=$(date +%s%N); $X rocq compile -R . S "$f.v" > "$f.out" 2>&1; st=$?; t1=$(date +%s%N)
    echo "== $f.v status $st $(( (t1 - t0) / 1000000 )) ms"
    grep -v -E 'Warning|deprecated|From Coq|hint-db|^\[|characters 0-35' "$f.out" || true
  done
} 2>&1 | sed "s|$BENCH|<bench-workdir>|g" | tee "$OUT/build.log"
allowed='ClassicalDedekindReals.sig_not_dec|ClassicalDedekindReals.sig_forall_dec|prop_ext|functional_extensionality_dep|Classical_Prop.classic|Ensembles.Extensionality_Ensembles'
if grep -E '^[A-Za-z_.]+ *:' Axioms.out | grep -vE '^(Axioms|Warning):' | grep -vE "^($allowed) *:"; then
  echo "an assumption beyond VST's axioms" | tee -a "$OUT/build.log"; exit 1
fi
echo "assumptions: VST's standard axioms only" | tee -a "$OUT/build.log"
