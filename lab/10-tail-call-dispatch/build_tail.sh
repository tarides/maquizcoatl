#!/usr/bin/env bash
# Issue #46, step 6: clean check of vm_tail.c's VST proof
# (plans/10-tail-call-dispatch.md; adapted from build.sh and from
# lab/10-generated-code/routes/vst/build.sh).
#   BENCH=<bench-workdir> T46_CPUS=<cpus> build_tail.sh OUT
# 1. copies experiment #9's Syntax.v and Vm.v (origin/main), experiment
#    #10's Spec.v and VmFacts.v (unchanged), the frozen vm/vm_tail.c
#    (sha256 checked), probe/tail.h, experiment #10's vm/vm.h and
#    vst/verif_vm_tail.v into a fresh directory;
# 2. refuses a proof escape (admit, Admitted, Axiom, Parameter, Hypothesis);
# 3. clightgen -normalize vm_tail.c, then rocq compile of every file, timed;
# 4. Print Assumptions of the six body lemmas: only VST's six axioms;
# 5. negative controls: the same proof against two mutants of vm_tail.c
#    must fail (h_fail tests retries > lim; h_push pushes pos + 1; h_push
#    tests sp > cap; h_end returns start - pos).
# Output in OUT, without absolute paths.
set -euo pipefail
: "${BENCH:?}" "${T46_CPUS:?}"
OUT=${1:?out}; mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
. "$BENCH/cache/env.sh"
EXP=$BENCH/exp/10-tail-call-dispatch; R=$EXP/repo; L=$R/lab/10-tail-call-dispatch
L10=$R/lab/10-generated-code
D=$EXP/work/vst-tail-clean
if [ -z "${T46_NEG_ONLY:-}" ]; then
rm -rf "$D"; mkdir -p "$D"; cd "$D"
for f in Syntax Vm; do git -C "$R" show "origin/main:lab/09-representative-proof/rocq/$f.v" > "$f.v"; done
cp "$L10/vm/rocq/Spec.v" "$L10/routes/vst/VmFacts.v" "$L10/vm/vm.h" "$L/vm/vm_tail.c" \
   "$L/probe/tail.h" "$L/vst/verif_vm_tail.v" .
printf '%s  vm_tail.c\n%s  tail.h\n%s  vm.h\n' \
  9ee1adb54d04d226c2d7dd6038a6dfb139c453e24f2c8c2916160918f2288ebb \
  fd308ef106164825aabeac0f0decf69cfd845a23e59837f215369d1c044803bf \
  bd26ccb3c7c61e69d8bd94147ad0a5f46f59e810bbdc13542a155f26d0699742 | sha256sum -c - > "$OUT/frozen.txt"
if grep -nwE 'admit|Admitted|Axiom|Parameter|Hypothesis' VmFacts.v Spec.v verif_vm_tail.v; then
  echo "proof escape: refused"; exit 1
fi
{
  echo 'Require Import VST.floyd.proofauto.'
  echo 'Require Import S.verif_vm_tail.'
  for b in body_h_str body_h_push body_h_jump body_h_fail body_h_end body_vm_match; do
    echo "Print Assumptions $b."
  done
} > Axioms.v
X="taskset -c $T46_CPUS opam exec --switch vst --"
red() { sed -e "s|$BENCH|<bench-workdir>|g" -e "s|$HOME|~|g"; }
{
  set +e; echo "== versions"; opam exec --switch vst -- rocq --version | head -1
  opam exec --switch vst -- clightgen -version | head -1
  echo "VST $(cat "$(opam exec --switch vst -- coqc -where)/user-contrib/VST/VERSION")"
  t0=$(date +%s%N); $X clightgen -normalize vm_tail.c; t1=$(date +%s%N)
  echo "== clightgen $(( (t1 - t0) / 1000000 )) ms"
  for f in Syntax Vm Spec vm_tail VmFacts verif_vm_tail Axioms; do
    t0=$(date +%s%N); $X rocq compile -R . S "$f.v" > "$f.out" 2>&1; st=$?; t1=$(date +%s%N)
    echo "== $f.v status $st $(( (t1 - t0) / 1000000 )) ms"
    grep -v -E 'Warning|deprecated|From Coq|hint-db|^\[|characters 0-35' "$f.out" || true
  done
} 2>&1 | red | tee "$OUT/build.log"
grep -q '^== verif_vm_tail.v status 0' "$OUT/build.log" || { echo "proof failed" | tee -a "$OUT/build.log"; exit 1; }
allowed='ClassicalDedekindReals.sig_not_dec|ClassicalDedekindReals.sig_forall_dec|prop_ext|functional_extensionality_dep|Classical_Prop.classic|Ensembles.Extensionality_Ensembles'
if grep -E '^[^[:space:]:]+ *:' Axioms.out | grep -vE '^(Axioms|Warning):' | grep -vE "^($allowed) *:"; then
  echo "an assumption beyond VST's axioms" | tee -a "$OUT/build.log"; exit 1
fi
echo "assumptions: VST's standard axioms only (six body lemmas)" | tee -a "$OUT/build.log"
grep -E '^[^[:space:]:]+ *:' Axioms.out | grep -vE '^(Axioms|Warning):' | cut -d: -f1 | sed 's/ *$//' | sort -u > "$OUT/axioms.txt"
fi
X="taskset -c $T46_CPUS opam exec --switch vst --"
red() { sed -e "s|$BENCH|<bench-workdir>|g" -e "s|$HOME|~|g"; }

# negative controls: each mutant of vm_tail.c must fail the same proof
#   retry: h_fail tests retries > lim instead of >=
#   push:  h_push stores pos + 1 as the alternative's position
#   cap:   h_push tests sp > cap, so it may push onto a full stack
#   end:   h_end returns start - pos, a wrong match length that cannot
#          overflow; every branch stays reachable, so the proof fails where
#          it shows the result satisfies vm_post_slice (pos - start + 1 was
#          tried first: it fails at its own overflow obligation)
# retry and cap make a branch unreachable (entailer! closes it), so they fail
# at a script divergence; end fails at the obligation itself.
# T46_NEG_ONLY=end runs only that control against the last clean directory.
negative() {  # name sed-expression grep-check
  N=$EXP/work/vst-tail-negative-$1; rm -rf "$N"; mkdir -p "$N"; cd "$N"
  cp "$D"/Syntax.v "$D"/Vm.v "$D"/Spec.v "$D"/VmFacts.v "$D"/vm.h "$D"/tail.h "$D"/verif_vm_tail.v .
  sed "$2" "$D/vm_tail.c" > vm_tail.c
  grep -q "$3" vm_tail.c
  {
    set +e
    $X clightgen -normalize vm_tail.c
    for f in Syntax Vm Spec vm_tail VmFacts; do $X rocq compile -R . S "$f.v" > /dev/null 2>&1; done
    $X rocq compile -R . S verif_vm_tail.v > verif_vm_tail.out 2>&1; st=$?
    echo "== negative control $1 ($3): verif_vm_tail.v status $st"
    grep -m1 -B1 -A3 'Error' verif_vm_tail.out
  } 2>&1 | red | tee -a "$OUT/negative.log"
  grep -q "negative control $1 .*status 0$" "$OUT/negative.log" && { echo "negative control $1 passed: the proof does not discriminate" | tee -a "$OUT/negative.log"; exit 1; }
  echo "negative control $1 fails as required" | tee -a "$OUT/negative.log"
}
: > "$OUT/negative.log"
if [ -n "${T46_NEG_ONLY:-}" ]; then  # one control, against the last clean directory
  case $T46_NEG_ONLY in
    end) negative end 's/  return pos - start;/  return start - pos;/' 'return start - pos;' ;;
    *) echo "unknown control $T46_NEG_ONLY"; exit 2 ;;
  esac
  exit 0
fi
negative retry 's/  if (retries >= lim) {/  if (retries > lim) {/' 'if (retries > lim) {'
negative push 's/  stack\[sp\].pos = pos;/  stack[sp].pos = pos + 1;/' 'stack\[sp\].pos = pos + 1;'
negative cap 's/  if (sp >= cap) {/  if (sp > cap) {/' 'if (sp > cap) {'
negative end 's/  return pos - start;/  return start - pos;/' 'return start - pos;'
