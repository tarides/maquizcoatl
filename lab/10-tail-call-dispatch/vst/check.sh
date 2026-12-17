#!/usr/bin/env bash
# Issue #46: one development check of a proof file on the vst switch, logged
# as an invocations.tsv row (run, pilot, time, command, input, sha256,
# status, note) in <exp>/work/vst/invocations.part.
#   BENCH=<bench-workdir> T46_CPUS=<cpus> [T46_WORK=<dir>] check.sh RUN FILE.v [NOTE]
# Works in <exp>/work/vst (or T46_WORK), where the proof files are copied;
# generates probe.v from the frozen probe.c on first use, when present.
set -uo pipefail
: "${BENCH:?}" "${T46_CPUS:?}"
RUN=${1:?run}; F=${2:?file}; NOTE=${3:-}
. "$BENCH/cache/env.sh"
W=${T46_WORK:-$BENCH/exp/10-tail-call-dispatch/work/vst}; cd "$W"
X="taskset -c $T46_CPUS opam exec --switch vst --"
if [ -f probe.c ] && [ ! -f probe.vo ]; then
  $X clightgen -normalize probe.c && $X rocq compile -R . S probe.v || exit 1
fi
t=$(date -u +%Y-%m-%dT%H:%M:%SZ); t0=$(date +%s)
$X rocq compile -R . S "$F" > "${F%.v}.out" 2>&1; st=$?
s=$(( $(date +%s) - t0 ))
printf '%s\tvst-probe\t%s\trocq compile (vst switch)\tlab/10-tail-call-dispatch/vst/%s\t%s\t%s\t%s s%s\n' \
  "$RUN" "$t" "$F" "$(sha256sum "$F" | cut -d' ' -f1)" "$st" "$s" "${NOTE:+; $NOTE}" >> invocations.part
grep -vE 'Warning|deprecated|hint-db|^\[|characters 0-35|^$' "${F%.v}.out" | sed "s|$BENCH|<bench-workdir>|g" | head -60
echo "status $st, $s s"
