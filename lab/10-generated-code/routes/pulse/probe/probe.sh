#!/bin/sh
# Pulse syntax and extraction probe (P4 Pulse route); run in its build dir.
set -eu
F="fstar.exe --cache_checked_modules --cache_dir cache --z3version 5.3.0"
mkdir -p cache
$INV probe-check Probe.fst $F Probe.fst
$F --codegen KrmlC --custard_entry_module Probe Probe.fst --odir krml
krml -skip-compilation -no-prefix Probe -tmpdir kc krml/Custard.krml > krml.log 2>&1 || { cat krml.log; exit 1; }
cat krml.log
$F --codegen C --custard_entry_module Probe --custard_c_no_prefix Probe Probe.fst --odir dc
ls kc dc
