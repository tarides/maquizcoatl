#!/usr/bin/env bash
# Issue #50: where the full VM loses on backtracking.  Run from
# <bench-workdir>/exp/10-gap-profile with the branch cloned to repo/.
#   CPUS=<complex> TIMED=<cpu> profile.sh build    counting VM, Oniguruma statistics build
#   ... profile.sh counts   operations per retry (VM counters, Oniguruma statistics)
#   ... profile.sh perf     perf stat per retry (needs perf_event_paranoid <= 1)
# Both catastrophic patterns, jq's syntax (2) and options (256), n = 4096:
# every binary stops at the 10,000,000-retry limit, so counts are per retry.
# Pids in milestone 2's cata.code: 0 = (a|aa)+(b|c), 1 = (?:a|aa)+(?:b|c).
set -euo pipefail
W=$(pwd); B=$(cd "$W/../.." && pwd); E10=$B/exp/10-generated-code; E48=$B/exp/10-tail-full
R=$W/repo; L=$R/lab/10-gap-profile; L10=$R/lab/10-generated-code
O=$W/out; mkdir -p "$O" "$W/bin" "$W/build"
CPUS=${CPUS:?}; TIMED=${TIMED:?}
T="taskset -c $CPUS"; TT="taskset -c $TIMED"
UP=$E10/repo/upstream
CODE=$E10/out/m2/work/cata/strict/cata.code
N=4096
redact() { sed "s|$B|<bench-workdir>|g; s|$HOME|~|g"; }
hex() { printf '%s' "$1" | od -An -tx1 | tr -d ' \n'; }
PATS=("(a|aa)+(b|c)" "(?:a|aa)+(?:b|c)")

case "$1" in
build)
  {
    $T cmake -S "$UP" -B "$W/build/onig-noopt-threaded-stats" -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS=OFF -DCMAKE_C_FLAGS="-DONIG_DONT_OPTIMIZE -DONIG_DEBUG_STATISTICS" > "$W/build/stats.cmake.log"
    $T make -C "$W/build/onig-noopt-threaded-stats" -j4 onig > "$W/build/stats.make.log"
    echo "onig-noopt-threaded-stats: built"
    $T gcc -O3 -DNDEBUG -I"$UP/src" -o "$W/bin/cref-stats" "$L10/driver/cref.c" "$L/stats_print.c" \
      "$W/build/onig-noopt-threaded-stats/libonig.a"
    $T gcc -std=gnu11 -O3 -DNDEBUG -I"$L10/vm" -c "$L/vm_full_count.c" -o "$W/bin/vm-full-count.o"
    $T gcc -O3 -DNDEBUG -I"$UP/src" -I"$L10/vm" -o "$W/bin/vmtime-full-count" "$L10/driver/vmtime.c" \
      "$W/bin/vm-full-count.o" "$E10/build/onig-threaded/libonig.a"
    gcc --version | head -1
    sha256sum "$L/vm_full_count.c" "$L/stats_print.c" "$L10/vm/vm_full.c" "$L10/driver/cref.c" "$L10/driver/vmtime.c"
  } 2>&1 | redact | tee "$O/build.txt"
  ;;
counts)
  {
    for i in 0 1; do
      p=${PATS[$i]}
      echo "== pattern $p (pid $i)"
      echo "-- VM (vm_full_count.c):"
      $TT "$W/bin/vmtime-full-count" cata "$CODE" $i $N 2>&1
      echo "-- Oniguruma noopt-threaded, ONIG_DEBUG_STATISTICS (non-zero opcodes):"
      $TT "$W/bin/cref-stats" cata 2 256 "$(hex "$p")" $N search 2>&1 | awk '$1+0 > 0 || !/^ *[0-9]/'
    done
  } 2>&1 | redact | tee "$O/counts.txt"
  ;;
perf)
  EV=instructions,cycles,branches,branch-misses
  {
    echo "event,value,pattern,binary"
    for i in 0 1; do
      p=${PATS[$i]}
      for b in "vm_full.c GCC 13.3|$E48/bin/vmtime-full-gcc13 cata $CODE $i $N" \
               "vm_full_tail.c GCC 15.2|$E48/bin/vmtime-full-tail-gcc15 cata $CODE $i $N" \
               "onig noopt-threaded|$E10/bin/cref-noopt-threaded cata 2 256 $(hex "$p") $N search" \
               "onig noopt-switch|$E10/bin/cref-noopt-switch cata 2 256 $(hex "$p") $N search"; do
        name=${b%%|*}; cmd=${b#*|}
        $TT perf stat -x, -r 5 -e $EV $cmd 2>&1 >/dev/null | grep -E "^[0-9]" | \
          awk -F, -v p="$p" -v n="$name" '{print $3 "," $1 "," p "," n}'
      done
    done
  } 2>&1 | redact | tee "$O/perf.csv"
  ;;
*) echo "usage: profile.sh build|counts|perf" >&2; exit 2 ;;
esac
