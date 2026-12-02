#!/bin/sh
# T4: the timed series of milestone 4, run m4 (run10.py with the four C
# reference columns and the VM columns interleaved in one series)
set -e
cd "$(dirname "$0")/../.."
export EXP=$(pwd) E10_CPUS=8-11,40-43 E10_TIMED=10
export E10_COLUMNS=match-threaded,match-switch,noopt-threaded,noopt-switch,vst-gcc,vst-ccomp,pulse-krml,pulse-direct,vst-gcc-O2
for k in short large cata; do
  echo "== $k start $(date -u +%FT%TZ)"
  python3 -I m4work/run10.py $k m4 10 > out/m4/series-$k.log 2>&1
  echo "== $k end $(date -u +%FT%TZ)"
done
python3 -I m4work/run10.py summary m4 > out/m4/summary.md
echo "== done $(date -u +%FT%TZ)"
