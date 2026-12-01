#!/bin/sh
# Experiment #10, P4 Pulse route: check modules during development.
# Run on the bench host from m3work/pulse:  src/chk.sh MODULE...
# Stages experiment #9's Syntax.fst and Vm.fst (from main), vm/fstar/Spec.fst
# and the route's modules into build/dev, then checks each MODULE.fst in
# order with Z3 5.3.0 (checked files cached), each logged by inv.sh.
set -eu
P=$(pwd)
B=$P/build/dev
mkdir -p "$B/cache"
cp "$P"/src/e09/Syntax.fst "$P"/src/e09/Vm.fst "$P"/src/Spec.fst "$P"/src/Vm*.fst "$B/"
cd "$B"
for m in "$@"; do
  INV_LOG=$P/log/inv.log taskset -c "${CPUS:-8-11,40-43}" "$P/src/inv.sh" "check" "$m.fst" \
    fstar.exe --cache_checked_modules --cache_dir cache --z3version 5.3.0 "$m.fst" || exit 1
done
