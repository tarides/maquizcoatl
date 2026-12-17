#!/bin/sh
# Issue #48: the timed series (run_full.py short and cata, run t48, 10
# interleaved runs), on the idle complex of milestone 4 (CPUs 8-11,40-43,
# timed on CPU 10).  Run from <bench-workdir>/exp/10-tail-full.
set -e
W=$(pwd)
export EXP=$W/../10-generated-code E10_CPUS=8-11,40-43 E10_TIMED=10
export T48_BIN=$W/bin T48_OUT=$W/out
export E10_COLUMNS=noopt-threaded,noopt-switch,full-gcc13,full-tail-gcc13,full-gcc15,full-tail-gcc15
mkdir -p out/t48
[ -e out/t48/work ] || ln -s "$EXP/out/m4/work" out/t48/work
for k in short cata; do
  echo "== $k start $(date -u +%FT%TZ)"
  python3 -I repo/lab/10-tail-full/run_full.py $k t48 10 > out/t48/series-$k.log 2>&1
  echo "== $k end $(date -u +%FT%TZ)"
done
python3 -I repo/lab/10-tail-full/run_full.py summary t48 > out/t48/summary.md
python3 -I repo/lab/10-tail-full/summarise_full.py out/t48 > out/t48/ratios.md
echo "== done $(date -u +%FT%TZ)"
