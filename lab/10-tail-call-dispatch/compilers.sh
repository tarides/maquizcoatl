#!/usr/bin/env bash
# Issue #46, step 3: compiler matrix on the frozen probe
# (plans/10-tail-call-dispatch.md).
#   BENCH=<bench-workdir> T46_CPUS=<cpus> compilers.sh OUT [SRC]
# SRC defaults to probe/probe.c.  For each cell:
#   - TAIL_GUARANTEED as the cell's preprocessor sees it;
#   - disassembly of h_step and h_jump: calls and indirect jumps
#     (a handler passes if it has no call);
#   - the stack-depth test: the binary runs 100,000,000 operations under
#     `ulimit -s 256` (native) or Node's default stack (wasm), and exits 0
#     on the closed form 50,000,000.  Exit 139 is a segmentation fault.
# Control cells (plain return, no tail-call optimisation) must crash.
# Output: OUT/matrix.tsv and OUT/disasm/<cell>.txt, without absolute paths.
set -uo pipefail
: "${BENCH:?}" "${T46_CPUS:?}"
OUT=${1:?out}; mkdir -p "$OUT/disasm"; OUT=$(cd "$OUT" && pwd)
. "$BENCH/cache/env.sh"
L=$BENCH/exp/10-tail-call-dispatch/repo/lab/10-tail-call-dispatch
SRC=${2:-$L/probe/probe.c}
D=$BENCH/exp/10-tail-call-dispatch/work/compilers; rm -rf "$D"; mkdir -p "$D"; cd "$D"
cp "$SRC" probe.c; cp "$L/probe/tail.h" .
printf '#include "tail.h"\nint tail_guaranteed = TAIL_GUARANTEED;\n' > tg.c
T="taskset -c $T46_CPUS"
LLVM=$BENCH/cache/llvm-23.1.5/bin
OPAMX="opam exec --switch vst --"
CF="-std=gnu11 -Wall -Wextra"
red() { sed -e "s|$BENCH|<bench-workdir>|g" -e "s|$HOME|~|g"; }

# cell name | compiler command | flags | kind (native, wasm) | role (cell, control)
cells() {
  for o in -O -O0; do echo "ccomp$o|$OPAMX ccomp|$o|native|cell"; done
  for o in -O0 -O1 -O2 -O3; do
    echo "gcc13$o|gcc|$CF $o|native|cell"
    echo "gcc15$o|gcc-15|$CF $o -Werror=musttail-local-addr|native|cell"
    echo "clang23$o|$LLVM/clang|$CF $o --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/13|native|cell"
  done
  for o in -O0 -O2; do
    echo "emcc$o|emcc|$o -sEXIT_RUNTIME=1 --profiling-funcs|wasm|cell"
    echo "emcc$o-tailcall|emcc|$o -mtail-call -sEXIT_RUNTIME=1 --profiling-funcs|wasm|cell"
  done
  echo "ctl-gcc13-O2-nosibcall|gcc|$CF -O2 -fno-optimize-sibling-calls -DTAIL_PLAIN|native|control"
  echo "ctl-ccomp-O-notailcalls|$OPAMX ccomp|-O -fno-tailcalls|native|control"
  echo "ctl-emcc-O2-plain|emcc|-O2 -DTAIL_PLAIN -sEXIT_RUNTIME=1 --profiling-funcs|wasm|control"
}

# per-function counts from objdump (native) or wasm-dis (wasm) text
count() {  # file func pattern
  awk -v f="$2" -v p="$3" '
    /^[0-9a-f]+ <.*>:$/ { inf = ($0 ~ "<" f ">:") ; next }
    /^ *\(func \$/      { inf = ($0 ~ "\\(func \\$" f "[ )]") ; next }
    inf && $0 ~ p { n++ }
    END { print n + 0 }' "$1"
}

. "$BENCH/cache/emsdk/emsdk_env.sh" > /dev/null 2>&1
printf 'cell\trole\tguaranteed\tbuild\th_step_calls\th_step_ijmp\th_jump_calls\th_jump_ijmp\trun_exit\trun_ms\tnote\n' > "$OUT/matrix.tsv"
while IFS='|' read -r cell cc flags kind role; do
  g=$($cc $flags -E tg.c 2>/dev/null | sed -n 's/.*tail_guaranteed = \([01]\);.*/\1/p')
  note=""
  if [ "$kind" = native ]; then
    $T $cc $flags -c probe.c -o "$cell.o" > "$cell.build" 2>&1; b=$?
    if [ $b -eq 0 ]; then
      $T $cc $flags probe.c -o "$cell.bin" >> "$cell.build" 2>&1; b=$?
      objdump -d --no-show-raw-insn "$cell.o" > "$OUT/disasm/$cell.txt"
      call='[[:space:]]call'; ijmp='[[:space:]]jmp[[:space:]]+[*]'
    fi
  else
    $T $cc $flags probe.c -o "$cell.js" > "$cell.build" 2>&1; b=$?
    if [ $b -eq 0 ]; then
      wasm-dis "$cell.wasm" > "$OUT/disasm/$cell.txt" 2>/dev/null
      call='[(]call_indirect|[(]call '; ijmp='[(]return_call'
    fi
  fi
  if [ $b -ne 0 ]; then
    note="build failed: $(grep -m1 -iE 'error' "$cell.build" | red | cut -c1-160)"
    printf '%s\t%s\t%s\t%s\t-\t-\t-\t-\t-\t-\t%s\n' "$cell" "$role" "${g:--}" "$b" "$note" >> "$OUT/matrix.tsv"
    continue
  fi
  d="$OUT/disasm/$cell.txt"
  sc=$(count "$d" h_step "$call"); sj=$(count "$d" h_step "$ijmp")
  jc=$(count "$d" h_jump "$call"); jj=$(count "$d" h_jump "$ijmp")
  for h in h_step h_jump; do  # a handler folded away cannot pass by having no call
    grep -qE "<$h>:|\(func \\\$$h[ )]" "$d" || note="${note:+$note; }$h absent from the binary"
  done
  # a handler with no indirect jump of its own has no per-handler dispatch,
  # and could reach a call through a shared stub
  [ "$sj" -eq 0 ] && note="${note:+$note; }h_step has no indirect jump"
  [ "$jj" -eq 0 ] && note="${note:+$note; }h_jump has no indirect jump"
  t0=$(date +%s%N)
  if [ "$kind" = native ]; then
    ( ulimit -s 256; exec $T timeout 300 "./$cell.bin" ) > "$cell.run" 2>&1; r=$?
  else
    $T timeout 300 "$EMSDK_NODE" "$cell.js" > "$cell.run" 2>&1; r=$?
    grep -q "Maximum call stack size exceeded" "$cell.run" && note="${note:+$note; }RangeError: Maximum call stack size exceeded"
    grep -q "Stack overflow detected" "$cell.run" && note="${note:+$note; }emscripten stack overflow (linear-memory stack)"
  fi
  t1=$(date +%s%N)
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$cell" "$role" "${g:--}" "$b" \
    "$sc" "$sj" "$jc" "$jj" "$r" "$(( (t1 - t0) / 1000000 ))" "$note" >> "$OUT/matrix.tsv"
done < <(cells)
sha256sum probe.c tail.h > "$OUT/sources.sha256"
column -t -s $'\t' "$OUT/matrix.tsv"
