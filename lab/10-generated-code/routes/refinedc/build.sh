#!/usr/bin/env bash
# Experiment #10, P2, RefinedC pilot: clean check of vm/vm.c against vm_post_slice.
#   BENCH=<bench-workdir> E10_CPUS=<cpus> routes/refinedc/build.sh OUT
# 1. checks that vm_rc.c and vm_rc.h, without their [[rc::...]] attributes and
#    //@ lines, are the frozen vm/vm.c (sha256 checked) and vm/vm.h, whitespace
#    aside: the annotated copies cannot change the code or the interface;
# 2. refuses a proof escape (rc::trust_me, rc::manual_proof, admit, Admitted,
#    Axiom, Parameter) in vm_rc.c and the Rocq files; RcFacts.v's section
#    hypotheses are discharged when the section closes (step 4 checks);
# 3. a fresh RefinedC project with theory S (experiment #9's Syntax.v and
#    Vm.v from origin/main, vm/rocq/Spec.v, routes/vst/VmFacts.v,
#    routes/refinedc/RcFacts.v), then refinedc check vm_rc.c on the refinedc
#    switch (RefinedC d0575839, Rocq 9.1.0), timed;
# 4. Print Assumptions type_vm_match: the standard axioms of experiment #5's
#    RefinedC route only.
# Output in OUT, without absolute paths.
set -euo pipefail
: "${BENCH:?}" "${E10_CPUS:?}"
OUT=${1:?out}; mkdir -p "$OUT"
. "$BENCH/cache/env.sh"
EXP=$BENCH/exp/10-generated-code; R=$EXP/repo; L=${E10_LAB:-$R/lab/10-generated-code}
rc() { opam exec --switch refinedc -- "$@"; }
FROZEN=50c1f3cc4ed43e09b11dc03d167936a4dfe09bbf1ed206d58055718ca31927a9
D=$EXP/m2work/rcclean/vm_rc; rm -rf "$EXP/m2work/rcclean"; mkdir -p "$D"; cd "$D"
{
echo "== 1. strip check"
echo "$FROZEN  $L/vm/vm.c" | sha256sum -c - | sed 's|.*: |vm/vm.c: |'
# rc:: attributes may span lines: join each file first
join() { tr '\n' '\f' < "$1" | sed -E 's/\[\[rc::([^]]|\][^]])*\]\]//g' | tr '\f' '\n'; }
[ "$(join "$L/routes/refinedc/vm_rc.c" | sed -E '/^\/\/@/d' | tr -d ' \t\n')" = "$(tr -d ' \t\n' < "$L/vm/vm.c")" ] \
  || { echo "vm_rc.c differs from vm/vm.c beyond its annotations"; exit 1; }
[ "$(join "$L/routes/refinedc/vm_rc.h" | sed -E '/^\/\/@/d; /#include <refinedc.h>/d' | tr -d ' \t\n')" = "$(tr -d ' \t\n' < "$L/vm/vm.h")" ] \
  || { echo "vm_rc.h differs from vm/vm.h beyond its annotations"; exit 1; }
echo "vm_rc.c is vm/vm.c plus annotations; vm_rc.h is vm/vm.h plus annotations"
echo "== 2. escape scan"
if grep -nE 'rc::trust_me|rc::manual_proof|\badmit\b|\bAdmitted\b|\bAxiom\b|\bParameter\b' \
     "$L/routes/refinedc/vm_rc.c" "$L/routes/refinedc/RcFacts.v" "$L/routes/vst/VmFacts.v" "$L/vm/rocq/Spec.v"; then
  echo "proof escape: refused"; exit 1
fi
echo "none"
echo "== 3. refinedc check"
rc refinedc --version 2>/dev/null | head -1 || true
rc rocq --version | head -1
rc refinedc init > /dev/null
mkdir -p S
for f in Syntax Vm; do git -C "$R" show "origin/main:lab/09-representative-proof/rocq/$f.v" > "S/$f.v"; done
printf '(rocq.theory\n (name S)\n (theories Stdlib))\n' > S/dune
sed -i 's/^extra_theories = \[\]$/extra_theories = ["S"]/' rc-project.toml
cp "$L/vm/rocq/Spec.v" "$L/routes/vst/VmFacts.v" "$L/routes/refinedc/RcFacts.v" S/
cp "$L/routes/refinedc/vm_rc.c" vm_rc.c; cp "$L/routes/refinedc/vm_rc.h" vm.h
set +e; t0=$(date +%s%N)
taskset -c "$E10_CPUS" opam exec --switch refinedc -- refinedc check vm_rc.c > check.log 2>&1; st=$?
t1=$(date +%s%N); set -e
grep -vE '^(at |Case distinction)|^\s*rocq ' check.log || true
echo "refinedc check status $st $(( (t1 - t0) / 1000000 )) ms"
[ "$st" = 0 ] || exit 1
echo "== 4. assumptions"
printf 'From refinedc.project.vm_rc.vm_rc Require Import generated_proof_vm_match.\nPrint Assumptions type_vm_match.\n' > proofs/vm_rc/assumptions.v
rc rocq compile -R _build/default/S S -R _build/default/proofs/vm_rc refinedc.project.vm_rc.vm_rc proofs/vm_rc/assumptions.v > assumptions.out 2>&1 \
  || { cat assumptions.out; echo "Print Assumptions failed"; exit 1; }
grep -vE 'Warning|deprecated|incompatible|at level|One of them|constr and|characters' assumptions.out
} 2>&1 | sed "s|$BENCH|<bench-workdir>|g" | tee "$OUT/build.log"
[ "${PIPESTATUS[0]}" = 0 ] || exit 1
allowed='FunctionalExtensionality\.functional_extensionality_dep|ClassicalEpsilon\.constructive_indefinite_description|Classical_Prop\.classic|PropExtensionality\.propositional_extensionality|ProofIrrelevance\.proof_irrelevance|Eqdep\.Eq_rect_eq\.eq_rect_eq|JMeq\.JMeq_eq'
if grep -E '^[A-Za-z_.]+ *:' "$D/assumptions.out" | grep -vE '^(Axioms|Warning):' | grep -vE "^($allowed)\b"; then
  echo "an assumption beyond the standard axioms" | tee -a "$OUT/build.log"; exit 1
fi
cp "$D/assumptions.out" "$OUT/assumptions.txt"
echo "assumptions: standard axioms only" | tee -a "$OUT/build.log"
