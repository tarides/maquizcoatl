#!/usr/bin/env bash
# Issue #46, step 2: which spelling of a tail call clightgen and ccomp
# accept (plans/10-tail-call-dispatch.md).
#   BENCH=<bench-workdir> T46_CPUS=<cpus> frontend.sh OUT
# S0-S2 are made from the frozen probe.c by replacing TAIL_RETURN; S3 is
# probe.c itself.  Also checks that CompCert defines __COMPCERT__.
set -uo pipefail
: "${BENCH:?}" "${T46_CPUS:?}"
OUT=${1:?out}; mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
. "$BENCH/cache/env.sh"
L=$BENCH/exp/10-tail-call-dispatch/repo/lab/10-tail-call-dispatch
D=$BENCH/exp/10-tail-call-dispatch/work/frontend; rm -rf "$D"; mkdir -p "$D"; cd "$D"
cp "$L/probe/probe.c" "$L/probe/tail.h" .
sed 's/TAIL_RETURN /return /' probe.c > s0.c
sed 's/TAIL_RETURN /__attribute__((musttail)) return /' probe.c > s1.c
sed 's/TAIL_RETURN /[[clang::musttail]] return /' probe.c > s2.c
cp probe.c s3.c
printf 'int compcert_defined = __COMPCERT__;\n' > cc.c
X="taskset -c $T46_CPUS opam exec --switch vst --"
{
  for v in s0 s1 s2 s3 cc; do
    echo "== $v.c: $(grep -m1 -o '[^ ]*return f(c, pc, acc, fuel)' $v.c || echo '(macro test)')"
    $X clightgen -normalize "$v.c" 2>&1; echo "clightgen exit $?"
    $X ccomp -c "$v.c" -o "$v.o" 2>&1; echo "ccomp exit $?"
  done
  echo "== sha256"; sha256sum probe.c tail.h s0.c s1.c s2.c
} 2>&1 | sed -e "s|$BENCH|<bench-workdir>|g" -e "s|$HOME|~|g" | tee "$OUT/frontend.txt"
cp s3.v "$OUT/probe.v" 2>/dev/null || true
