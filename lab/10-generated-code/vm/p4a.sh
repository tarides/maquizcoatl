#!/bin/sh
# Experiment #10, P4a: check vm/vm_full.c against onig-threaded on every
# case of both tiers (plans/10-generated-code.md, P4; vm/DESIGN.md 6.5),
# and check that clightgen accepts it.
# Run on the bench host from <bench-workdir>, with the lab directory
# copied to m3work/ and the run's CPU list in CPUS (one idle cache
# complex).  Outputs: out/m3/vmcheck/.
#   vm/p4a.sh build|check|probes|clightgen
set -eu
W=$(pwd)
L=$W/m3work
O=$W/out/m3/vmcheck
CPUS=${CPUS:?set CPUS to the cache complex}
mkdir -p "$O"
case "$1" in
build)
  taskset -c "$CPUS" gcc -O3 -DNDEBUG -Wall -I"$W/repo/upstream/src" -I"$L/vm" \
    -o "$W/bin/vmcheck_full" "$L/driver/vmcheck_full.c" "$L/vm/vm_full.c" \
    "$W/build/onig-threaded/libonig.a"
  ;;
check)
  for t in strict translated; do
    for fam in jq php vscode longphp; do
      taskset -c "$CPUS" "$W/bin/vmcheck_full" "$W/out/m2/work/$t/$fam.work" \
        "$W/out/m2/work/$t/$fam.code" > "$O/$t.$fam.vm" 2> "$O/$t.$fam.log"
      cut -d' ' -f1 "$O/$t.$fam.vm" > "$O/$t.$fam.cids"
      # the reference lines of the same calls (milestone 1, onig-threaded,
      # onig_match_with_param per start position)
      awk 'NR==FNR { want[$1] = 1; next } ($1 in want)' "$O/$t.$fam.cids" \
        "$W/out/m1/agree/$t.$fam.match-threaded" > "$O/$t.$fam.ref"
      n=$(wc -l < "$O/$t.$fam.vm")
      nref=$(wc -l < "$O/$t.$fam.ref")
      diff "$O/$t.$fam.ref" "$O/$t.$fam.vm" > "$O/$t.$fam.diff" || true
      nd=$(grep -c '^>' "$O/$t.$fam.diff" || true)
      echo "$t $fam $(cat "$O/$t.$fam.log") vm_lines=$n ref_lines=$nref differ=$nd"
    done
  done | tee "$O/summary.txt"
  ;;
probes)
  # the paths the workloads miss (vm/p4a_probes.py): compile, classify,
  # then vm_full against onig-threaded per position, as check does
  P=$W/out/m3/probe
  rm -rf "$P"; mkdir -p "$P/dump/probe"
  python3 -I "$L/vm/p4a_probes.py" "$P"
  taskset -c "$CPUS" "$W/bin/dumpc" "$P/probe.all.work" "$P/dump/probe"
  python3 -I "$L/classify/classify.py" classify "$P" probe
  for t in strict translated; do
    taskset -c "$CPUS" "$W/bin/cref-threaded" agree "$P/$t/probe.work" match > "$O/$t.probe.ref"
    taskset -c "$CPUS" "$W/bin/vmcheck_full" "$P/$t/probe.work" "$P/$t/probe.code" \
      > "$O/$t.probe.vm" 2> "$O/$t.probe.log"
    diff "$O/$t.probe.ref" "$O/$t.probe.vm" > "$O/$t.probe.diff" || true
    nd=$(grep -c '^>' "$O/$t.probe.diff" || true)
    echo "$t probe $(cat "$O/$t.probe.log") vm_lines=$(wc -l < "$O/$t.probe.vm") ref_lines=$(wc -l < "$O/$t.probe.ref") differ=$nd"
    # stack capacity: with a small capacity every result is the
    # unlimited one or -15 (DESIGN.md 3, item 3)
    for k in 1 2 4 8; do
      VM_STACK_CAP=$k taskset -c "$CPUS" "$W/bin/vmcheck_full" "$P/$t/probe.work" \
        "$P/$t/probe.code" > "$O/$t.probe.cap$k" 2>/dev/null
      awk -v k=$k -v t=$t 'NR==FNR { u[$1] = $0; next }
        { if ($0 == u[$1]) same++; else if ($2 == -15) lim++; else bad++ }
        END { printf "%s probe cap=%d same=%d stack_limit=%d other=%d\n", t, k, same, lim, bad }' \
        "$O/$t.probe.vm" "$O/$t.probe.cap$k"
    done
  done | tee "$O/probe.summary.txt"
  ;;
clightgen)
  # the opam root holding the vst switch (as routes/vst/build.sh)
  . "$W/../../cache/env.sh"
  d=$O/clightgen
  rm -rf "$d"; mkdir -p "$d"
  cp "$L/vm/vm_full.c" "$L/vm/vm_full.h" "$d/"
  cd "$d"
  { opam exec --switch=vst -- clightgen -version | head -1
    opam exec --switch=vst -- clightgen -normalize vm_full.c
    opam exec --switch=vst -- rocq compile vm_full.v
  } > clightgen.log 2>&1
  echo "clightgen and rocq compile of vm_full.v: ok" | tee -a clightgen.log
  ;;
esac
