#!/bin/sh
# Experiment #10, P4 Pulse route: run one check invocation and log it
# (time_utc at start, label, input file, input sha256 at run time, exit
# status, seconds) to $INV_LOG, so that invocations.tsv gets every
# check with its source digest.
#   inv.sh LABEL INPUT cmd args...
# INPUT is the source the check is about (a file, or "-").
set -u
label=$1 input=$2; shift 2
log=${INV_LOG:?set INV_LOG}
t0=$(date -u +%Y-%m-%dT%H:%M:%SZ); s0=$(date +%s)
if [ -f "$input" ]; then d=$(sha256sum "$input" | cut -d' ' -f1); else d=-; fi
"$@"; st=$?
printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$t0" "$label" "$(basename "$input")" "$d" "$st" "$(($(date +%s) - s0))" >> "$log"
exit $st
