#!/bin/bash
# T5: the Pulse brittleness matrix, run m4: Z3 5.3.0, 4.15.3, 4.13.3, each
# with the default seed and seeds 1-10, one check at a time
cd "$(dirname "$0")/../.."
export BENCH_WORKDIR=$(cd ../.. && pwd) CPUS=8-11,40-43
for v in 5.3.0 4.15.3 4.13.3; do
  for s in default 1 2 3 4 5 6 7 8 9 10; do
    echo "== $v $s start $(date -u +%FT%TZ)"
    flock timed.lock m4work/routes/pulse/brittle.sh fstar $v $s m4 || echo "== $v $s brittle.sh exit $?"
  done
done
echo "== done $(date -u +%FT%TZ)"
