#!/usr/bin/env bash
# Issue #46, stage 2 (plans/10-tail-call-dispatch.md, steps 5 and 3 on the
# slice).
#   BENCH=<bench-workdir> T46_CPUS=<cpus> slice.sh agree OUT
#     vmcheck (experiment #10's driver/vmcheck.c, unedited) linked with
#     vm_tail.c, built by GCC 13.3 and GCC 15.2 at -O3 -DNDEBUG as in
#     milestone 2, on the pilot's inputs (<exp10>/out/m2/work/strict/<fam>.{work,code});
#     each output is compared byte for byte with vm.c's, built and run by
#     the same vmcheck in the same run (and the stored <exp10>/out/m2/
#     vmcheck/<fam>.vm is compared with it), and with the Oniguruma reference
#     (<fam>.ref, onig-threaded, restricted to the slice's calls listed in
#     <fam>.cids, as milestone 2 compared).
#   BENCH=... T46_CPUS=... slice.sh cells OUT
#     step 3's matrix on vm_tail.c: disassembly of the four dispatching
#     handlers (calls; indirect jumps or wasm return_call*) and, for native
#     cells, the stack-depth test: driver/vmtime_slice.c `cata` on the
#     step 7 pattern (pid 1) at n = 4096 under `ulimit -s 256`, which must
#     stop at the 10,000,000-retry limit (n=4096 result=-17 outcome=limit),
#     as vm.c does.  wasm cells are compiled and disassembled only (a run
#     needs libonig built for wasm).  Two controls must crash.
# Output in OUT, without absolute paths.
set -uo pipefail
: "${BENCH:?}" "${T46_CPUS:?}"
CMD=${1:?agree|cells}; OUT=${2:?out}; mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
. "$BENCH/cache/env.sh"
E=$BENCH/exp/10-tail-call-dispatch; L=$E/repo/lab/10-tail-call-dispatch
E10=$BENCH/exp/10-generated-code; L10=$E/repo/lab/10-generated-code
UP=$E10/repo/upstream/src; ONIG=$E10/build/onig-threaded/libonig.a
T="taskset -c $T46_CPUS"
LLVM=$BENCH/cache/llvm-23.1.5/bin
OPAMX="opam exec --switch vst --"
red() { sed -e "s|$BENCH|<bench-workdir>|g" -e "s|$HOME|~|g"; }
D=$E/work/slice-$CMD; rm -rf "$D"; mkdir -p "$D"; cd "$D"
cp "$L/vm/vm_tail.c" "$L/probe/tail.h" "$L10/vm/vm.h" "$L10/vm/vm.c" .
sha256sum vm_tail.c tail.h vm.h vm.c > "$OUT/sources.sha256"

if [ "$CMD" = agree ]; then
  for cc in gcc gcc-15; do
    $T $cc -O3 -DNDEBUG -I"$UP" -I. -o "vmcheck-tail-$cc" "$L10/driver/vmcheck.c" vm_tail.c "$ONIG" \
      2>&1 | grep -v 'unused parameter\|^ *[0-9]* |\|^ *|\|In function' | red
  done
  # vm.c in the same run, so that the comparison does not rest on a stored file
  $T gcc -O3 -DNDEBUG -I"$UP" -I. -o vmcheck-vm "$L10/driver/vmcheck.c" vm.c "$ONIG" 2>&1 | red
  {
    for fam in jq php vscode longphp; do
      W=$E10/out/m2/work/strict
      sha256sum "$W/$fam.work" "$W/$fam.code" | sed "s|$W/||"
      for cc in gcc gcc-15; do
        $T "./vmcheck-tail-$cc" "$W/$fam.work" "$W/$fam.code" > "$fam.$cc.out" 2> "$fam.$cc.log"
        n=$(wc -l < "$fam.$cc.out")
        [ -f "$fam.vm.out" ] || $T ./vmcheck-vm "$W/$fam.work" "$W/$fam.code" > "$fam.vm.out" 2> /dev/null
        cmp -s "$fam.$cc.out" "$fam.vm.out" && v=equal || v=DIFFERS
        cmp -s "$fam.vm.out" "$E10/out/m2/vmcheck/$fam.vm" && sv="stored <fam>.vm equal" || sv="stored <fam>.vm DIFFERS"
        V=$E10/out/m2/vmcheck
        awk 'NR == FNR { c[$1]; next } ($1 in c)' "$V/$fam.cids" "$V/$fam.ref" > "$fam.ref.slice"
        cmp -s "$fam.$cc.out" "$fam.ref.slice" && o=equal || o=DIFFERS
        echo "$fam $cc: calls=$n vs vm.c (built now): $v; vs onig-threaded: $o; $sv; $(cat "$fam.$cc.log")"
      done
    done
  } 2>&1 | red | tee "$OUT/agree.txt"
  grep -q DIFFERS "$OUT/agree.txt" && exit 1
  exit 0
fi

# cells
CF="-std=gnu11 -Wall -Wextra -Wno-unused-parameter"
cells() {
  for o in -O -O0; do echo "ccomp$o|$OPAMX ccomp|$o|native|cell"; done
  for o in -O0 -O1 -O2 -O3; do
    echo "gcc13$o|gcc|$CF $o|native|cell"
    echo "gcc15$o|gcc-15|$CF $o -Werror=musttail-local-addr|native|cell"
    echo "clang23$o|$LLVM/clang|$CF $o --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/13|native|cell"
  done
  for o in -O0 -O2; do
    echo "emcc$o|emcc|$o|wasm|cell"
    echo "emcc$o-tailcall|emcc|$o -mtail-call|wasm|cell"
  done
  echo "ctl-gcc13-O2-nosibcall|gcc|$CF -O2 -fno-optimize-sibling-calls -DTAIL_PLAIN|native|control"
  echo "ctl-ccomp-O-notailcalls|$OPAMX ccomp|-O -fno-tailcalls|native|control"
}
count() {  # file func pattern
  awk -v f="$2" -v p="$3" '
    /^[0-9a-f]+ <.*>:$/ { inf = ($0 ~ "<" f ">:") ; next }
    inf && $0 ~ p { n++ }
    END { print n + 0 }' "$1"
}
. "$BENCH/cache/emsdk/emsdk_env.sh" > /dev/null 2>&1
mkdir -p "$OUT/disasm"
CATA=$E10/out/m2/work/cata/strict/cata.code
# reference: vm.c, GCC 13.3 -O3, the step 7 baseline
gcc -O3 -DNDEBUG -I"$UP" -I. -o vmtime-ref "$L/driver/vmtime_slice.c" vm.c "$ONIG" 2>/dev/null
REF=$( (ulimit -s 256; exec $T ./vmtime-ref cata "$CATA" 1 4096) | sed 's/ sec=.*//')
echo "reference (vm.c, GCC 13.3 -O3, ulimit -s 256): $REF" | tee "$OUT/reference.txt"
H="h_str h_push h_jump h_fail"
{ printf 'cell\trole\tguaranteed\tbuild'; for h in $H; do printf '\t%s_calls\t%s_ijmp' $h $h; done; printf '\trun\tms\tnote\n'; } > "$OUT/matrix.tsv"
printf '#include "tail.h"\nint tail_guaranteed = TAIL_GUARANTEED;\n' > tg.c
while IFS='|' read -r cell cc flags kind role; do
  g=$($cc $flags -E tg.c 2>/dev/null | sed -n 's/.*tail_guaranteed = \([01]\);.*/\1/p')
  note=""; run="-"; ms="-"
  $T $cc $flags -I. -c vm_tail.c -o "$cell.o" > "$cell.build" 2>&1; b=$?
  if [ $b -ne 0 ]; then
    printf '%s\t%s\t%s\t%s' "$cell" "$role" "${g:--}" "$b" >> "$OUT/matrix.tsv"
    for h in $H; do printf '\t-\t-' >> "$OUT/matrix.tsv"; done
    printf '\t-\t-\tbuild failed: %s\n' "$(grep -m1 -i error "$cell.build" | red | cut -c1-160)" >> "$OUT/matrix.tsv"
    continue
  fi
  if [ "$kind" = native ]; then
    objdump -d --no-show-raw-insn "$cell.o" > "$OUT/disasm/$cell.txt"
    call='[[:space:]]call'; ijmp='[[:space:]]jmp[[:space:]]+[*]'
  else
    "$EMSDK/upstream/bin/llvm-objdump" -d "$cell.o" > "$OUT/disasm/$cell.txt"
    call='[[:space:]]call(_indirect)?[[:space:]]'; ijmp='[[:space:]]return_call(_indirect)?[[:space:]]'
  fi
  counts=""
  for h in $H; do
    grep -q "<$h>:" "$OUT/disasm/$cell.txt" || note="${note:+$note; }$h absent"
    hc=$(count "$OUT/disasm/$cell.txt" $h "$call"); hj=$(count "$OUT/disasm/$cell.txt" $h "$ijmp")
    [ "$hj" -eq 0 ] && note="${note:+$note; }$h has no indirect jump"
    counts="$counts\t$hc\t$hj"
  done
  if [ "$kind" = native ]; then
    gcc -O3 -DNDEBUG -I"$UP" -I. -o "vmtime-$cell" "$L/driver/vmtime_slice.c" "$cell.o" "$ONIG" 2>/dev/null
    t0=$(date +%s%N)
    ( ulimit -s 256; exec $T timeout 300 "./vmtime-$cell" cata "$CATA" 1 4096 ) > "$cell.run" 2>&1; r=$?
    t1=$(date +%s%N); ms=$(( (t1 - t0) / 1000000 ))
    if [ $r -eq 0 ] && [ "$(sed 's/ sec=.*//' "$cell.run")" = "$REF" ]; then run=same; else run="exit $r"; fi
  fi
  printf "%s\t%s\t%s\t%s$counts\t%s\t%s\t%s\n" "$cell" "$role" "${g:--}" "$b" "$run" "$ms" "$note" >> "$OUT/matrix.tsv"
done < <(cells)
column -t -s $'\t' "$OUT/matrix.tsv"
