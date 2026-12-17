#!/usr/bin/env bash
# Issue #48: tail-call dispatch on experiment #10's full VM, timing only.
# Run from <bench-workdir>/exp/10-tail-full with the branch cloned to repo/.
#   CPUS=<complex> full.sh build    VM objects and vmcheck-/vmtime- binaries
#   CPUS=<complex> full.sh agree    milestone 4's agreement (m4.sh agree) for
#                                   the new columns: both tiers, every family,
#                                   P4a's probes and their stack caps, against
#                                   onig-threaded (out/m3/vmcheck/*.ref) and
#                                   vm_full.c (out/m3/vmcheck/*.vm)
#   CPUS=<complex> full.sh disasm   calls and indirect jumps per handler
# Columns: full-gcc13, full-gcc15 (vm_full.c, unedited), full-tail-gcc13,
# full-tail-gcc15 (vm_full_tail.c); every VM object at -O3 -DNDEBUG, the
# drivers (experiment #10's vmcheck_full.c and vmtime.c, unedited) always
# GCC 13.3 -O3 -DNDEBUG, as milestone 4's vm/m4.sh build.
# Prints no host name, address or absolute path.
set -euo pipefail
W=$(pwd); B=$(cd "$W/../.." && pwd); E10=$B/exp/10-generated-code
R=$W/repo; L=$R/lab/10-tail-full; L10=$R/lab/10-generated-code
O=$W/out; mkdir -p "$O" "$W/bin"
CPUS=${CPUS:?set CPUS to the cache complex}
T="taskset -c $CPUS"
ONIG="-I$E10/repo/upstream/src"; LIBONIG=$E10/build/onig-threaded/libonig.a
INC="-I$L10/vm -I$R/lab/10-tail-call-dispatch/probe"
CF="-std=gnu11 -O3 -DNDEBUG -Wall -Wextra"
COLS="full-gcc13 full-gcc15 full-tail-gcc13 full-tail-gcc15"
redact() { sed "s|$B|<bench-workdir>|g; s|$HOME|~|g"; }
src() { case $1 in full-tail-*) echo "$L/vm_full_tail.c" ;; *) echo "$L10/vm/vm_full.c" ;; esac; }
cc() { case $1 in *-gcc15) echo gcc-15 ;; *) echo gcc ;; esac; }

case "$1" in
build)
  cd "$W/bin"
  {
    gcc --version | head -1; gcc-15 --version | head -1
    sha256sum "$L10/vm/vm_full.c" "$L10/vm/vm_full.h" "$L/vm_full_tail.c" "$R/lab/10-tail-call-dispatch/probe/tail.h" \
      "$L10/driver/vmcheck_full.c" "$L10/driver/vmtime.c"
    for c in $COLS; do
      echo "== $c: $(cc $c) $CF -c $(basename "$(src $c)")"
      $T $(cc $c) $CF $INC -c "$(src $c)" -o "vm-$c.o" 2>&1
      $T gcc -O3 -DNDEBUG -Wall $ONIG $INC -o "vmcheck-$c" "$L10/driver/vmcheck_full.c" "vm-$c.o" "$LIBONIG" 2>&1
      $T gcc -O3 -DNDEBUG -Wall -Wextra $ONIG $INC -o "vmtime-$c" "$L10/driver/vmtime.c" "vm-$c.o" "$LIBONIG" 2>&1
    done
  } 2>&1 | redact | tee "$O/build.txt"
  ;;
agree)
  V=$E10/out/m3/vmcheck; WK=$E10/out/m4/work; A=$O/agree; rm -rf "$A"; mkdir -p "$A"
  for c in $COLS; do
    for t in strict translated; do
      for fam in jq php vscode longphp probe; do
        if [ $fam = probe ]; then wk=$E10/out/m3/probe/$t/probe.work cd_=$E10/out/m3/probe/$t/probe.code
        else wk=$WK/$t/$fam.work cd_=$WK/$t/$fam.code; fi
        $T "$W/bin/vmcheck-$c" "$wk" "$cd_" > "$A/$c.$t.$fam.vm" 2> "$A/$c.$t.$fam.log"
        nref=$(diff "$V/$t.$fam.ref" "$A/$c.$t.$fam.vm" | grep -c '^>' || true)
        nvm=$(cmp -s "$V/$t.$fam.vm" "$A/$c.$t.$fam.vm" && echo same || echo DIFFERENT)
        echo "$c $t $fam $(cat "$A/$c.$t.$fam.log") lines=$(wc -l < "$A/$c.$t.$fam.vm") differ_onig=$nref vs_vm_full_m3=$nvm"
      done
      for k in 1 2 4 8; do
        PR=$E10/out/m3/probe/$t
        VM_STACK_CAP=$k $T "$W/bin/vmcheck-$c" "$PR/probe.work" "$PR/probe.code" > "$A/$c.$t.probe.cap$k" 2>/dev/null
        nvm=$(cmp -s "$V/$t.probe.cap$k" "$A/$c.$t.probe.cap$k" && echo same || echo DIFFERENT)
        echo "$c $t probe cap=$k vs_vm_full_m3=$nvm"
      done
    done
  done | redact | tee "$O/agree.txt"
  ;;
disasm)
  mkdir -p "$O/disasm"
  for c in $COLS; do
    objdump -d --no-show-raw-insn "$W/bin/vm-$c.o" | redact > "$O/disasm/$c.txt"
    printf '%s: ' "$c"
    awk '/^[0-9a-f]+ <.*>:$/ {f=$2} /\tcall/ {c[f]++} /(\t|notrack )jmp +\*/ {j[f]++}
         END {for (k in j) printf "%s ijmp=%d calls=%d; ", k, j[k], c[k]+0; print ""}' "$O/disasm/$c.txt"
  done | tee "$O/disasm.txt"
  ;;
*) echo "usage: full.sh build|agree|disasm" >&2; exit 2 ;;
esac
