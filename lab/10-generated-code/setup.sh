#!/bin/sh
# Experiment #10, milestone 1 (plan steps 1-2, 5): setup on the bench host.
# Usage: EXP=<exp> E10_CPUS=<cpu list of one L3 complex> setup.sh STEP
#   check     disk floor (20 GB free, as experiment #5's scripts)
#   clone     clone of this branch, upstream at f95747b, origin/main fetched
#   cbuild    the five Oniguruma builds (plan step 2), dispatch probe,
#             regexec.c.o hashes, test_utf8 on each build
#   tools     the C drivers: cref against the four timing builds, dumpc
#             against onig-dump
#   subjects  experiment #12's 1 MiB subjects, copied and checked
#             (needs E12=<bench-workdir>/exp/12-ffi-vs-native)
# No opam switch is used. Every job runs under taskset on E10_CPUS, at
# most 4 in parallel. Output never prints absolute paths.
set -eu
: "${EXP:?}" "${E10_CPUS:?}"
TS="taskset -c $E10_CPUS"
CFLAGS_E11="-O3 -DNDEBUG"   # experiment #11's build.sh, line 12
R="$EXP/repo"; B="$EXP/build"; BIN="$EXP/bin"
mkdir -p "$B" "$BIN"
case "$1" in
check)
  avail=$(df --output=avail -BG "$EXP" | tail -1 | tr -dc 0-9)
  echo "free disk: ${avail} GB"
  [ "$avail" -ge 20 ] || { echo "less than 20 GB free: stop" >&2; exit 1; }
  ;;
clone)
  [ -d "$R" ] || git clone -q --recurse-submodules -b exp/10-generated-code \
    https://github.com/tarides/maquizcoatl.git "$R"
  git -C "$R" pull -q --ff-only
  git -C "$R" submodule update -q --init
  git -C "$R" fetch -q origin main
  test "$(git -C "$R/upstream" rev-parse HEAD)" = f95747b462de672b6f8dbdeb478245ddf061ca53
  echo "repo $(git -C "$R" rev-parse --short HEAD), main $(git -C "$R" rev-parse --short origin/main), upstream f95747b"
  ;;
cbuild)
  # experiment #11's dispatch probe, read from main (plan step 1)
  git -C "$R" show origin/main:experiments/11-perf-baselines/dispatch_probe.c > "$B/dispatch_probe.c"
  for v in threaded switch noopt-threaded noopt-switch; do
    extra=""
    case $v in *switch) extra="-DONIG_DISABLE_DIRECT_THREADING";; esac
    case $v in noopt-*) extra="$extra -DONIG_DONT_OPTIMIZE";; esac
    $TS cmake -S "$R/upstream" -B "$B/onig-$v" -DCMAKE_BUILD_TYPE=Release \
      -DBUILD_SHARED_LIBS=OFF -DCMAKE_C_FLAGS="$extra" > "$B/onig-$v.cmake.log"
    $TS make -C "$B/onig-$v" -j4 onig test_utf8 > "$B/onig-$v.make.log"
    gcc $CFLAGS_E11 $extra -I"$B/onig-$v" -I"$R/upstream/src" -o "$BIN/probe-$v" "$B/dispatch_probe.c"
    printf 'onig-%s: %s; test_utf8: %s\n' "$v" "$("$BIN/probe-$v")" \
      "$(cd "$B/onig-$v/test" && $TS ./test_utf8 2>/dev/null | grep RESULT)"
  done
  $TS cmake -S "$R/upstream" -B "$B/onig-dump" -DCMAKE_BUILD_TYPE=Debug \
    -DBUILD_SHARED_LIBS=OFF -DCMAKE_C_FLAGS=-DONIG_DEBUG_COMPILE > "$B/onig-dump.cmake.log"
  $TS make -C "$B/onig-dump" -j4 onig test_utf8 > "$B/onig-dump.make.log"
  printf 'onig-dump: test_utf8: %s\n' "$(cd "$B/onig-dump/test" && $TS ./test_utf8 2>/dev/null | grep RESULT)"
  (cd "$B" && sha256sum onig-*/CMakeFiles/onig.dir/src/regexec.c.o)
  for p in "threaded switch" "noopt-threaded noopt-switch"; do
    set -- $p
    if cmp -s "$B/onig-$1/CMakeFiles/onig.dir/src/regexec.c.o" "$B/onig-$2/CMakeFiles/onig.dir/src/regexec.c.o"; then
      echo "regexec.c.o identical in onig-$1 and onig-$2" >&2; exit 1
    fi
  done
  echo "regexec.c.o differs between threaded and switch, with and without the optimiser"
  ;;
tools)
  for v in threaded switch noopt-threaded noopt-switch; do
    $TS gcc $CFLAGS_E11 -Wall -I"$R/upstream/src" "$R/lab/10-generated-code/driver/cref.c" \
      "$B/onig-$v/libonig.a" -o "$BIN/cref-$v"
  done
  $TS gcc -O2 -Wall -I"$R/upstream/src" "$R/lab/10-generated-code/driver/dumpc.c" \
    "$B/onig-dump/libonig.a" -o "$BIN/dumpc"
  (cd "$BIN" && sha256sum cref-* dumpc)
  ;;
subjects)
  : "${E12:?}"
  mkdir -p "$EXP/subjects"
  for f in src-1m log-1m; do cp "$E12/subjects/$f" "$EXP/subjects/$f"; done
  # sizes and sha256 (abbreviated) recorded by experiment #12
  # (lab/results/2026-11-19-exp-12-provenance.md, subjects table)
  cd "$EXP/subjects"
  check() { s=$(stat -c %s "$1"); h=$(sha256sum "$1" | cut -d' ' -f1)
    case "$s:$h" in "$2:$3"*"$4") echo "$1 bytes=$s sha256=$h (matches experiment #12)";;
      *) echo "$1 bytes=$s sha256=$h DOES NOT MATCH experiment #12" >&2; exit 1;; esac; }
  check src-1m 1048516 3cf852ad 4910
  check log-1m 1048533 37929e1f 59be
  ;;
*) echo "unknown step $1" >&2; exit 2;;
esac
