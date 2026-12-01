#!/bin/sh
# Experiment #10, P4 Pulse route (plans/10-generated-code.md, P4, stack C):
# clean check of the proof, extraction to C through KaRaMeL and through
# F*'s direct C back end, interface check, -O3 -DNDEBUG builds, and
# agreement with onig-threaded and with vm/vm_full.c on both tiers and
# P4a's probes (untimed).
# Run on the bench host from <bench-workdir>/exp/10-generated-code/m3work/pulse,
# with src/ holding routes/pulse/, src/e09/ experiment #9's Syntax.fst and
# Vm.fst from main, src/Spec.fst = vm/fstar/Spec.fst, src/vm_full.h and
# src/vmcheck_full.c from vm/ and driver/; CPUS the run's cache complex.
# Outputs: build/clean/, <bench-workdir>/exp/10-generated-code/out/m3/pulse/.
# Prints no hostnames, addresses or absolute paths.
set -eu
CPUS=${CPUS:?set CPUS to the cache complex}
P=$(pwd)
E=$(cd "$P/../.." && pwd)
B=$P/build/clean
O=$E/out/m3/pulse
T="taskset -c $CPUS"
INV="$P/src/inv.sh"
export INV_LOG=$P/log/inv.log
t0=$(date +%s)
step() { echo "== $* ($(($(date +%s) - t0)) s, $(date -u +%H:%M:%SZ))"; }
rm -rf "$B"; mkdir -p "$B/cache" "$O"
cp "$P"/src/e09/Syntax.fst "$P"/src/e09/Vm.fst "$P"/src/Spec.fst "$P"/src/Vm*.fst \
   "$P"/src/abi_check.c "$P"/src/vm_full.h "$B/"
cd "$B"
FS=$(dirname "$(dirname "$(command -v fstar.exe)")")
KINC="-I $FS/include/krml -I $FS/lib/krml/dist/minimal"

step "versions"
fstar.exe --version | sed -n '1p;/^commit=/p'
krml -version | head -1
gcc --version | head -1
"$FS/lib/fstar/z3-5.3.0/bin/z3" --version 2>/dev/null || ls "$FS/lib/fstar" | grep z3
sha256sum Syntax.fst Vm.fst Spec.fst VmTypes.fst VmRel.fst VmPulse.fst

step "1. proof escapes (VmTypes, VmRel, VmPulse)"
if grep -nE '\b(admit|admit_|assume|assume_|magic|unsafe_coerce|Admit|Assume)\b|admit_smt_queries|--lax|--admit' \
     VmTypes.fst VmRel.fst VmPulse.fst; then
  echo "a proof escape is present, refused"; exit 1
fi
echo "proof escapes: none"

step "2. F* check, Z3 5.3.0, default seed, rlimits as written, --admit_smt_queries false"
F="fstar.exe --cache_checked_modules --cache_dir cache --z3version 5.3.0 --admit_smt_queries false"
for m in Syntax Vm Spec VmTypes VmRel VmPulse; do
  s=$(date +%s)
  $INV clean-check "$m.fst" $T $F "$m.fst" > "check.$m.log" 2>&1 || { cat "check.$m.log"; exit 1; }
  echo "$m: $(grep -c '^Verified module' "check.$m.log") verified, $(($(date +%s) - s)) s"
done

step "3. extraction, KaRaMeL (--codegen KrmlC, krml -no-prefix)"
$INV extract-krml VmPulse.fst $T $F --codegen KrmlC --custard_entry_module VmPulse VmPulse.fst --odir krml > extract-krml.log 2>&1 || { cat extract-krml.log; exit 1; }
$INV krml VmPulse.fst krml -skip-compilation -no-prefix VmPulse -no-prefix VmTypes -tmpdir kc krml/Custard.krml > krml.log 2>&1 || { cat krml.log; exit 1; }
grep -i warn krml.log || echo "krml: no warning"

step "4. extraction, direct C back end (--codegen C)"
$INV extract-c VmPulse.fst $T $F --codegen C --custard_entry_module VmPulse \
  --custard_c_no_prefix VmPulse --custard_c_no_prefix VmTypes VmPulse.fst --odir dc > extract-c.log 2>&1 || { cat extract-c.log; exit 1; }
grep -i warn extract-c.log || echo "direct C: no warning"
for f in kc/Custard.c kc/Custard.h dc/Custard.c dc/Custard.h; do
  echo "generated $f: $(wc -l < "$f") lines, sha256 $(sha256sum "$f" | cut -d' ' -f1)"
done

step "5. interface check against vm_full.h (-Werror), then -O3 -DNDEBUG builds"
CF="-std=gnu11 -O3 -DNDEBUG -Wall -Wextra"
for e in kc dc; do
  $INV abi-$e abi_check.c gcc $CF -Werror -I "$e" -I . $KINC -c abi_check.c -o "abi_$e.o"
  echo "$e: interface and layouts as vm_full.h"
  $INV cc-$e "$e/Custard.c" gcc $CF -I "$e" $KINC -c "$e/Custard.c" -o "vm_$e.o" 2> "cc-$e.log" || { cat "cc-$e.log"; exit 1; }
  cat "cc-$e.log"
  $T gcc -O3 -DNDEBUG -Wall -I"$E/repo/upstream/src" -I. -o "$E/bin/vmcheck_pulse_$e" \
    "$P/src/vmcheck_full.c" "vm_$e.o" "$E/build/onig-threaded/libonig.a"
  echo "$e: vmcheck_pulse_$e built"
done

step "6. agreement on both tiers (against onig-threaded and vm_full.c)"
V=$E/out/m3/vmcheck
for e in kc dc; do
  for t in strict translated; do
    for fam in jq php vscode longphp; do
      $T "$E/bin/vmcheck_pulse_$e" "$E/out/m2/work/$t/$fam.work" "$E/out/m2/work/$t/$fam.code" \
        > "$O/$e.$t.$fam.vm" 2> "$O/$e.$t.$fam.log"
      nref=$(diff "$V/$t.$fam.ref" "$O/$e.$t.$fam.vm" | grep -c '^>' || true)
      nvm=$(cmp -s "$V/$t.$fam.vm" "$O/$e.$t.$fam.vm" && echo same || echo DIFFERENT)
      echo "$e $t $fam $(cat "$O/$e.$t.$fam.log") lines=$(wc -l < "$O/$e.$t.$fam.vm") differ_onig=$nref vs_vm_full=$nvm"
    done
    PR=$E/out/m3/probe/$t
    $T "$E/bin/vmcheck_pulse_$e" "$PR/probe.work" "$PR/probe.code" > "$O/$e.$t.probe.vm" 2> "$O/$e.$t.probe.log"
    nref=$(diff "$V/$t.probe.ref" "$O/$e.$t.probe.vm" | grep -c '^>' || true)
    nvm=$(cmp -s "$V/$t.probe.vm" "$O/$e.$t.probe.vm" && echo same || echo DIFFERENT)
    echo "$e $t probe $(cat "$O/$e.$t.probe.log") lines=$(wc -l < "$O/$e.$t.probe.vm") differ_onig=$nref vs_vm_full=$nvm"
    for k in 1 2 4 8; do
      VM_STACK_CAP=$k $T "$E/bin/vmcheck_pulse_$e" "$PR/probe.work" "$PR/probe.code" > "$O/$e.$t.probe.cap$k" 2>/dev/null
      nvm=$(cmp -s "$V/$t.probe.cap$k" "$O/$e.$t.probe.cap$k" && echo same || echo DIFFERENT)
      echo "$e $t probe cap=$k vs_vm_full=$nvm"
    done
  done
done | tee "$O/summary.txt"
step "done"
