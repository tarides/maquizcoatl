#!/bin/bash
# Experiment #10, milestone 4 (plans/10-generated-code.md, "Timing and
# review"): T1 build, T2 agreement and T3 dispatch inspection of the
# timed VM columns, and the inputs of the T4 series (run10.py with
# E10_COLUMNS).
# Run on the bench host from <bench-workdir>/exp/10-generated-code, with
# this branch's lab/10-generated-code/ copied to m4work/, CPUS the run's
# cache complex (one idle L3 complex).  Outputs: out/m4/.  Prints no
# hostnames, addresses or absolute paths.
#   vm/m4.sh prep        out/m4/work = run m2's work files (decision M), plus
#                        the bytecode of the large-subject patterns
#                        (<tier>/large.code: dumpc + classify.py on large.work)
#   vm/m4.sh regen       the Pulse VM checked and extracted again in a fresh
#                        directory; the generated C compared with the committed
#                        routes/pulse/gen/ (byte for byte)
#   vm/m4.sh build       T1: the VM objects of every column, each generated
#                        header included (abi_check.c, -Werror), warnings kept;
#                        vmcheck-<col> (T2) and vmtime-<col> (T4) linked with each
#   vm/m4.sh agree       T2: every column on both tiers and P4a's probes, against
#                        onig-threaded (out/m3/vmcheck/*.ref) and vm_full.c (GCC)
#   vm/m4.sh disasm      T3: the dispatch of vm_match in each object
# Columns (run10.py VMCOLUMNS): vst-gcc, vst-ccomp, pulse-krml,
# pulse-direct, and the optional vst-gcc-O2.
set -euo pipefail
W=$(pwd)
L=$W/m4work
O=$W/out/m4
CPUS=${CPUS:?set CPUS to the cache complex}
T="taskset -c $CPUS"
mkdir -p "$O"
. "$W/../../cache/env.sh"
FS=$(dirname "$(dirname "$(command -v fstar.exe)")")
KINC="-I $FS/include/krml -I $FS/lib/krml/dist/minimal"
ONIG="-I$W/repo/upstream/src"
LIBONIG=$W/build/onig-threaded/libonig.a
CF="-std=gnu11 -O3 -DNDEBUG -Wall -Wextra"   # CFLAGS_E11's -O3 -DNDEBUG, warnings on
COLS="vst-gcc vst-ccomp pulse-krml pulse-direct vst-gcc-O2"
FROZEN_C=6f1fe45288f9d42fd93d92c40586c3e0804a9ede302670cdd2456b8d4c29f6e4
FROZEN_H=0bd094ee7420b70334a7eca22244c85236cc496753b96d9765f421a1f0a7237d
redact() { sed "s|$W|<exp>|g; s|$FS|<fstar>|g; s|$HOME|~|g"; }

case "$1" in
prep)
  rm -rf "$O/work"; cp -a "$W/out/m2/work" "$O/work"
  for t in strict translated; do
    d=$O/work/$t/largecode; rm -rf "$d"; mkdir -p "$d/dump/large"
    cp "$O/work/$t/large.work" "$d/large.all.work"
    $T "$W/bin/dumpc" "$d/large.all.work" "$d/dump/large"
    python3 -I "$L/classify/classify.py" classify "$d" large
    cp "$d/$t/large.code" "$O/work/$t/large.code"
    # every large-subject pattern of the tier has bytecode in that tier
    want=$(grep -c '^P' "$O/work/$t/large.work"); got=$(grep -c '^K' "$O/work/$t/large.code")
    echo "$t large patterns=$want with_code=$got"
    [ "$want" = "$got" ]
  done | tee "$O/prep.txt"
  ;;
regen)
  d=$W/m4work-regen; rm -rf "$d"; mkdir -p "$d/cache"; cd "$d"
  git -C "$W/repo" show origin/main:lab/09-representative-proof/fstar/Syntax.fst > Syntax.fst
  git -C "$W/repo" show origin/main:lab/09-representative-proof/fstar/Vm.fst > Vm.fst
  cp "$L/vm/fstar/Spec.fst" "$L"/routes/pulse/Vm*.fst .
  F="fstar.exe --cache_checked_modules --cache_dir cache --z3version 5.3.0 --admit_smt_queries false"
  {
    fstar.exe --version | sed -n '1p;/^commit=/p'; krml -version | head -1
    sha256sum Syntax.fst Vm.fst Spec.fst VmTypes.fst VmRel.fst VmPulse.fst
    for m in Syntax Vm Spec VmTypes VmRel VmPulse; do
      s=$(date +%s); $T $F "$m.fst" > "check.$m.log" 2>&1 || { redact < "check.$m.log"; exit 1; }
      echo "$m: verified, $(($(date +%s) - s)) s"
    done
    $T $F --codegen KrmlC --custard_entry_module VmPulse VmPulse.fst --odir krml > extract-krml.log 2>&1
    $T krml -skip-compilation -no-prefix VmPulse -no-prefix VmTypes -tmpdir kc krml/Custard.krml > krml.log 2>&1
    $T $F --codegen C --custard_entry_module VmPulse --custard_c_no_prefix VmPulse \
      --custard_c_no_prefix VmTypes VmPulse.fst --odir dc > extract-c.log 2>&1
    for p in "kc krml" "dc direct"; do set -- $p
      for f in Custard.c Custard.h; do
        if cmp -s "$1/$f" "$L/routes/pulse/gen/$2/$f"; then r=identical; else r=DIFFERENT; fi
        echo "regenerated $2/$f: $r ($(sha256sum "$1/$f" | cut -c1-64))"
      done
    done
  } 2>&1 | redact | tee "$O/regen.txt"
  ;;
build)
  B=$O/build; rm -rf "$B"; mkdir -p "$B"; cd "$B"
  cp "$L/vm/vm_full.c" "$L/vm/vm_full.h" "$L/routes/pulse/abi_check.c" .
  { echo "$FROZEN_C  vm_full.c"; echo "$FROZEN_H  vm_full.h"; } | sha256sum -c -
  mkdir -p krml direct
  cp "$L"/routes/pulse/gen/krml/Custard.* krml/; cp "$L"/routes/pulse/gen/direct/Custard.* direct/
  {
    gcc --version | head -1
    opam exec --switch vst -- ccomp -version | head -1
    echo "== vst-gcc: gcc $CF -c vm_full.c"
    $T gcc $CF -c vm_full.c -o vm-vst-gcc.o 2>&1
    echo "== vst-gcc-O2: gcc ${CF/-O3/-O2} -c vm_full.c"
    $T gcc ${CF/-O3/-O2} -c vm_full.c -o vm-vst-gcc-O2.o 2>&1
    # CompCert: its default optimisation level (-O), NDEBUG as the others;
    # -Wall enables CompCert's own warnings
    echo "== vst-ccomp: ccomp -O -DNDEBUG -Wall -c vm_full.c"
    $T opam exec --switch vst -- ccomp -O -DNDEBUG -Wall -c vm_full.c -o vm-vst-ccomp.o 2>&1
    for p in "krml pulse-krml" "direct pulse-direct"; do set -- $p
      echo "== $2: abi_check.c against $1/Custard.h (-Werror)"
      $T gcc $CF -Werror -I "$1" -I . $KINC -c abi_check.c -o "abi-$2.o" 2>&1
      echo "== $2: gcc $CF -I $1 <krml includes> -c $1/Custard.c"
      $T gcc $CF -I "$1" $KINC -c "$1/Custard.c" -o "vm-$2.o" 2>&1
    done
    for c in $COLS; do
      $T gcc -O3 -DNDEBUG -Wall $ONIG -I. -o "$W/bin/vmcheck-$c" "$L/driver/vmcheck_full.c" "vm-$c.o" "$LIBONIG" 2>&1
      $T gcc -O3 -DNDEBUG -Wall -Wextra $ONIG -I. -o "$W/bin/vmtime-$c" "$L/driver/vmtime.c" "vm-$c.o" "$LIBONIG" 2>&1
      echo "$c: vm object $(sha256sum "vm-$c.o" | cut -c1-16)…, vmcheck-$c and vmtime-$c built"
    done
    size vm-*.o
  } 2>&1 | redact | tee "$O/build.txt"
  ;;
agree)
  V=$W/out/m3/vmcheck; A=$O/agree; rm -rf "$A"; mkdir -p "$A"
  for c in $COLS; do
    for t in strict translated; do
      for fam in jq php vscode longphp probe; do
        if [ $fam = probe ]; then wk=$W/out/m3/probe/$t/probe.work cd_=$W/out/m3/probe/$t/probe.code
        else wk=$O/work/$t/$fam.work cd_=$O/work/$t/$fam.code; fi
        $T "$W/bin/vmcheck-$c" "$wk" "$cd_" > "$A/$c.$t.$fam.vm" 2> "$A/$c.$t.$fam.log"
        nref=$(diff "$V/$t.$fam.ref" "$A/$c.$t.$fam.vm" | grep -c '^>' || true)
        nvm=$(cmp -s "$V/$t.$fam.vm" "$A/$c.$t.$fam.vm" && echo same || echo DIFFERENT)
        echo "$c $t $fam $(cat "$A/$c.$t.$fam.log") lines=$(wc -l < "$A/$c.$t.$fam.vm") differ_onig=$nref vs_vm_full_m3=$nvm"
      done
      for k in 1 2 4 8; do
        PR=$W/out/m3/probe/$t
        VM_STACK_CAP=$k $T "$W/bin/vmcheck-$c" "$PR/probe.work" "$PR/probe.code" > "$A/$c.$t.probe.cap$k" 2>/dev/null
        nvm=$(cmp -s "$V/$t.probe.cap$k" "$A/$c.$t.probe.cap$k" && echo same || echo DIFFERENT)
        echo "$c $t probe cap=$k vs_vm_full_m3=$nvm"
      done
    done
  done | tee "$O/agree.txt"
  ;;
disasm)
  B=$O/build; D=$O/disasm; rm -rf "$D"; mkdir -p "$D"; cd "$B"
  for c in $COLS; do
    objdump -d -r --no-show-raw-insn "vm-$c.o" > "$D/$c.s"
    # vm_match's body: from its symbol to the next symbol
    awk '/^[0-9a-f]+ <vm_match>:/{on=1; print; next} /^[0-9a-f]+ <.*>:/{on=0} on' "$D/$c.s" > "$D/$c.vm_match.s"
    n=$(grep -c . "$D/$c.vm_match.s")
    ind=$(grep -cE 'jmp +\*|notrack jmp' "$D/$c.vm_match.s" || true)
    rod=$(grep -cE 'R_X86_64_(32S|32|64|PC32)[[:space:]]+\.rodata' "$D/$c.vm_match.s" || true)
    cmpn=$(grep -cE '\bcmp' "$D/$c.vm_match.s" || true)
    echo "$c: vm_match $n lines, indirect jumps $ind, .rodata relocations $rod, compares $cmpn"
    grep -nE 'jmp +\*|notrack jmp' "$D/$c.vm_match.s" | sed "s/^/  $c: /" || true
  done | tee "$O/disasm.txt"
  ;;
*) echo "usage: m4.sh prep|regen|build|agree|disasm" >&2; exit 2 ;;
esac
