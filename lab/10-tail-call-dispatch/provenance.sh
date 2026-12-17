#!/usr/bin/env bash
# Issue #46: provenance of the bench host and toolchains (adapted from
# lab/10-generated-code/provenance.sh; no cmake, upstream or cref part).
#   BENCH=<bench-workdir> T46_CPUS=<cpus> provenance.sh
# Prints no absolute path, host name or address.
set -uo pipefail
: "${BENCH:?}" "${T46_CPUS:?}"
. "$BENCH/cache/env.sh"
R=$BENCH/exp/10-tail-call-dispatch/repo
LLVM=$BENCH/cache/llvm-23.1.5/bin
red() { sed -e "s|$BENCH|<bench-workdir>|g" -e "s|$HOME|~|g"; }
{
  echo "date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "cpu: $(lscpu | sed -n 's/^Model name: *//p')"
  echo "nproc: $(nproc)"
  echo "kernel: $(uname -r)"
  echo "os: $(. /etc/os-release; echo "$PRETTY_NAME")"
  echo "glibc: $(ldd --version | head -1)"
  echo "ulimit -s (default): $(ulimit -s)"
  echo "repo: $(git -C "$R" log -1 --format='%h %s')"
  echo "gcc: $(gcc --version | head -1)"
  echo "gcc-15: $(gcc-15 --version | head -1)"
  echo "gcc-15 packages: $(dpkg-query -W -f='${Package}=${Version} ' gcc-15 cpp-15 gcc-15-base libgcc-15-dev gcc-15-x86-64-linux-gnu cpp-15-x86-64-linux-gnu)"
  echo "clang: $("$LLVM/clang" --version | head -1)"
  echo "llvm tarball: $(cd "$BENCH/cache/dl" && sha256sum LLVM-23.1.5-Linux-X64.tar.xz)"
  echo "objdump: $(objdump --version | head -1)"
  echo "ccomp: $(opam exec --switch vst -- ccomp -version | head -1)"
  echo "clightgen: $(opam exec --switch vst -- clightgen -version | head -1) (CompCert 3.18 prints 3.17)"
  echo "rocq: $(opam exec --switch vst -- rocq --version | head -1)"
  echo "VST: $(cat "$(opam exec --switch vst -- coqc -where)/user-contrib/VST/VERSION")"
  ( . "$BENCH/cache/emsdk/emsdk_env.sh" > /dev/null 2>&1
    echo "emcc: $(emcc --version | head -1)"
    echo "emcc clang: $("$EMSDK/upstream/bin/clang" --version | head -1)"
    echo "node (EMSDK_NODE): $("$EMSDK_NODE" --version)" )
  echo "cpus: $T46_CPUS"
  echo "loadavg: $(cat /proc/loadavg)"
  echo "disk free: $(df -h "$BENCH" | awk 'NR==2 {print $4}')"
} 2>&1 | red
