#!/bin/sh
# KaRaMeL ETernary reproduction (P4 Pulse route); run in its build dir.
set -u
F="fstar.exe --cache_checked_modules --cache_dir cache --z3version 5.3.0"
mkdir -p cache
$INV probe-tern Tern.fst $F Tern.fst || exit 1
$F --codegen KrmlC --custard_entry_module Tern Tern.fst --odir krml > /dev/null 2>&1
krml -skip-compilation -no-prefix Tern -tmpdir kc krml/Custard.krml 2>&1 | grep -v "✔" | tail -4
echo "krml status: $?"
