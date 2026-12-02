#!/usr/bin/env bash
# Experiment #10, P1 (plans/10-generated-code.md): toolchain checks on the
# bench host.  Usage:
#   BENCH=<bench-workdir> E10_CPUS=<one L3 complex> vm/p1.sh STEP OUT
# STEP:
#   rocq    experiment #9's Rocq files (rocq/: the definitions and the
#           proof of main_theorem) and vm/rocq/Spec.v, compiled on the
#           vst switch (Rocq 9.2.0) and the refinedc switch (Rocq 9.1.0);
#           Print Assumptions main_theorem on each
#   vst     clightgen on vm/vm.c and vm/p1/probe.c; the switch probe
#           (forward_if on Sswitch) with a funspec mentioning #9's Vm.vm
#   rc      RefinedC project with #9's Syntax and Vm as theory S; the
#           switch probe with an annotation mentioning Vm.vm; refinedc
#           check on vm/vm.c without annotations (front end only)
# Every opam command names its switch; no install, no shared state
# changed.  Output (OUT) never contains absolute paths.
set -euo pipefail
: "${BENCH:?}" "${E10_CPUS:?}"
STEP=${1:?step} OUT=${2:?out}
. "$BENCH/cache/env.sh"
EXP=$BENCH/exp/10-generated-code
R=$EXP/repo; L=${E10_LAB:-$R/lab/10-generated-code}
W=$EXP/m2work/p1; mkdir -p "$W" "$OUT"
TS="taskset -c $E10_CPUS"
on() { local sw=$1; shift; opam exec --switch "$sw" -- "$@"; }
FILES9="Syntax Sem Compile Vm Statement ProofA ProofSem ProofSim Proof"
src9() { git -C "$R" show "origin/main:lab/09-representative-proof/rocq/$1.v"; }
red() { sed "s|$BENCH|<bench-workdir>|g"; }
t() { local t0 t1 st; t0=$(date +%s%N); set +e; "$@"; st=$?; set -e; t1=$(date +%s%N)
      echo "   [$(( (t1 - t0) / 1000000 )) ms, status $st]"; return $st; }

case $STEP in
rocq)
  for sw in vst refinedc; do
    d=$W/rocq-$sw; rm -rf "$d"; mkdir -p "$d"; cd "$d"
    for f in $FILES9; do src9 "$f" > "$f.v"; done
    cp "$L/vm/rocq/Spec.v" .
    printf 'From S Require Import Proof.\nPrint Assumptions main_theorem.\n' > Axioms.v
    {
      echo "== switch $sw: $(on "$sw" rocq --version | head -1)"
      for f in $FILES9 Spec Axioms; do
        echo "== rocq compile -R . S $f.v"
        t $TS opam exec --switch "$sw" -- rocq compile -R . S "$f.v" 2>&1 || true
      done
    } 2>&1 | red | tee "$OUT/rocq-$sw.log"
  done ;;
vst)
  d=$W/vst; rm -rf "$d"; mkdir -p "$d"; cd "$d"
  for f in Syntax Vm; do src9 "$f" > "$f.v"; done
  cp "$L/vm/vm.c" "$L/vm/vm.h" "$L/vm/p1/probe.c" "$L/vm/p1/verif_probe.v" .
  {
    echo "== versions"
    on vst rocq --version | head -1
    on vst clightgen -version | head -1
    echo "VST $(cat "$(on vst coqc -where)/user-contrib/VST/VERSION")"
    for f in Syntax Vm; do echo "== rocq compile -R . S $f.v"; t $TS opam exec --switch vst -- rocq compile -R . S "$f.v" 2>&1 || true; done
    for c in vm probe; do
      echo "== clightgen -normalize $c.c"; t $TS opam exec --switch vst -- clightgen -normalize "$c.c" 2>&1 || true
      echo "== rocq compile -R . S $c.v"; t $TS opam exec --switch vst -- rocq compile -R . S "$c.v" 2>&1 || true
    done
    echo "== rocq compile -R . S verif_probe.v"
    t $TS opam exec --switch vst -- rocq compile -R . S verif_probe.v 2>&1 || true
  } 2>&1 | red | tee "$OUT/vst.log" ;;
rc)
  d=$W/rc; rm -rf "$d"; mkdir -p "$d/probe" "$d/vmc"
  for p in probe vmc; do
    cd "$d/$p"
    on refinedc refinedc init > /dev/null
    mkdir -p S
    for f in Syntax Vm; do src9 "$f" > "S/$f.v"; done
    printf '(rocq.theory\n (name S)\n (theories Stdlib))\n' > S/dune
    sed -i 's/^extra_theories = \[\]$/extra_theories = ["S"]/' rc-project.toml
    grep -q 'extra_theories = \["S"\]' rc-project.toml
  done
  cp "$L/vm/p1/probe_rc.c" "$d/probe/"
  cp "$L/vm/vm.c" "$L/vm/vm.h" "$d/vmc/"
  {
    echo "== versions"
    on refinedc refinedc --version
    on refinedc rocq --version | head -1
    echo "== probe: refinedc check probe_rc.c"
    (cd "$d/probe" && t $TS opam exec --switch refinedc -- refinedc check probe_rc.c 2>&1) || true
    echo "== vm.c (no annotations): refinedc check vm.c"
    (cd "$d/vmc" && t $TS opam exec --switch refinedc -- refinedc check vm.c 2>&1) || true
  } 2>&1 | red | tee "$OUT/rc.log" ;;
*) echo "unknown step $STEP" >&2; exit 2 ;;
esac
