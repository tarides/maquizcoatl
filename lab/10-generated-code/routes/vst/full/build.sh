#!/usr/bin/env bash
# Experiment #10, P4, VST: clean check of vm/vm_full.c against vm_post.
#   BENCH=<bench-workdir> E10_CPUS=<cpus> routes/vst/full/build.sh OUT
# 1. copies experiment #9's Syntax.v and Vm.v (from origin/main), vm/rocq/Spec.v,
#    the pilot's routes/vst/VmFacts.v (unchanged), routes/vst/full/*.v, and the
#    frozen vm/vm_full.c and vm/vm_full.h (sha256 checked) into a fresh directory;
# 2. refuses a proof escape (admit, Admitted, Axiom, Parameter, Hypothesis);
# 3. clightgen -normalize vm_full.c, then rocq compile of every file on the vst
#    switch (VST 2.17, CompCert 3.18, Rocq 9.2.0), each timed;
# 4. Print Assumptions body_vm_match: only VST's six standard axioms may appear.
# Output in OUT, without absolute paths.
set -euo pipefail
: "${BENCH:?}" "${E10_CPUS:?}"
OUT=${1:?out}; mkdir -p "$OUT"
. "$BENCH/cache/env.sh"
EXP=$BENCH/exp/10-generated-code; R=$EXP/repo; L=${E10_LAB:-$R/lab/10-generated-code}
D=$EXP/m3work/vst-full-clean; rm -rf "$D"; mkdir -p "$D"; cd "$D"
FROZEN_C=6f1fe45288f9d42fd93d92c40586c3e0804a9ede302670cdd2456b8d4c29f6e4
FROZEN_H=0bd094ee7420b70334a7eca22244c85236cc496753b96d9765f421a1f0a7237d
for f in Syntax Vm; do git -C "$R" show "origin/main:lab/09-representative-proof/rocq/$f.v" > "$f.v"; done
cp "$L/vm/rocq/Spec.v" "$L/routes/vst/VmFacts.v" "$L/routes/vst/full/FullFacts.v" \
   "$L/routes/vst/full/FullRep.v" "$L/routes/vst/full/verif_vm_full.v" \
   "$L/vm/vm_full.c" "$L/vm/vm_full.h" .
{ echo "$FROZEN_C  vm_full.c"; echo "$FROZEN_H  vm_full.h"; } | sha256sum -c - > "$OUT/frozen.txt"
if grep -nwE 'admit|Admitted|Axiom|Parameter|Hypothesis' VmFacts.v FullFacts.v FullRep.v verif_vm_full.v Spec.v; then
  echo "proof escape: refused"; exit 1
fi
printf 'Require Import VST.floyd.proofauto.\nRequire Import S.verif_vm_full.\nPrint Assumptions body_vm_match.\n' > Axioms.v
X="taskset -c $E10_CPUS opam exec --switch vst --"
{
  set +e; echo "== versions"; opam exec --switch vst -- rocq --version | head -1
  opam exec --switch vst -- clightgen -version | head -1
  echo "VST $(cat "$(opam exec --switch vst -- coqc -where)/user-contrib/VST/VERSION")"
  t0=$(date +%s%N); $X clightgen -normalize vm_full.c; t1=$(date +%s%N)
  echo "== clightgen $(( (t1 - t0) / 1000000 )) ms"
  for f in Syntax Vm Spec vm_full VmFacts FullFacts FullRep verif_vm_full Axioms; do
    t0=$(date +%s%N); $X rocq compile -R . S "$f.v" > "$f.out" 2>&1; st=$?; t1=$(date +%s%N)
    echo "== $f.v status $st $(( (t1 - t0) / 1000000 )) ms"
    grep -v -E 'Warning|deprecated|From Coq|hint-db|^\[|characters 0-35|Suggestion' "$f.out" || true
  done
} 2>&1 | sed "s|$BENCH|<bench-workdir>|g" | tee "$OUT/build.log"
allowed='ClassicalDedekindReals.sig_not_dec|ClassicalDedekindReals.sig_forall_dec|prop_ext|functional_extensionality_dep|Classical_Prop.classic|Ensembles.Extensionality_Ensembles'
if ! grep -q '^Axioms:' Axioms.out; then echo "no assumption report" | tee -a "$OUT/build.log"; exit 1; fi
if grep -E '^[A-Za-z_.]+ *:' Axioms.out | grep -vE '^(Axioms|Warning):' | grep -vE "^($allowed) *:"; then
  echo "an assumption beyond VST's axioms" | tee -a "$OUT/build.log"; exit 1
fi
grep -E '^[A-Za-z_.]+ *:' Axioms.out | grep -vE '^(Axioms|Warning):' | sed 's/ *:.*//' > "$OUT/assumptions.txt"
echo "assumptions: VST's standard axioms only" | tee -a "$OUT/build.log"
