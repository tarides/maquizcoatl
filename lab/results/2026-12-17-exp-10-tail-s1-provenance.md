# Experiment #10 follow-up (issue #46), entry 1: provenance of stage 1

**What.** Run conditions of stage 1, run `s1`, of issue #46
(`plans/10-tail-call-dispatch.md`): the probe, its front-end test, the
compiler matrix and the VST proof.

**Why.** Every later entry of the run refers here.

## Provenance (all entries of run `s1`)

- **Code.**
  - Branch `exp/10-tail-call-dispatch`, draft PR #47; plan at `9308863`, after the Fable plan review.
  - Probe: `probe/probe.c` frozen at sha256 `4e0efc10…6c31`, the second freeze; the first, `1aea4fb5…f56c`, had a `const` table (entry 3). `probe/tail.h` at `fd308ef1…03bf`.
  - Scripts at `0eb5cb9` (provenance, steps 2 and 3) and `cddd6cf` (`build.sh`, step 4).
- **Machine.** The bench host: AMD EPYC 7502P, 64 CPUs, Ubuntu 24.04.5 LTS, kernel 6.8.0-100-generic, glibc 2.39, default `ulimit -s` 8192 KiB. Builds and runs are pinned with `taskset -c 8-11,40-43`; the host was idle (load average 0.01).
- **Toolchains** (`lab/10-tail-call-dispatch/provenance.sh`, output in `2026-12-17-exp-10-tail-s1-raw/provenance.txt`):

| Tool | Version | Source |
|---|---|---|
| GCC | 13.3.0 (Ubuntu 13.3.0-6ubuntu2~24.04.2) | system |
| GCC | 15.2.0 (15.2.0-14ubuntu1~24~ppa1) | apt, Ubuntu toolchain PPA, installed 2026-12-17 08:21:59-08:22:01Z; packages `gcc-15`, `cpp-15`, `gcc-15-base`, `libgcc-15-dev` and the two `x86-64-linux-gnu` helpers, nothing else (decision B, amended) |
| Clang | 23.1.5 (`392dfff97d29`) | `<cache>/llvm-23.1.5`, unpacked from `LLVM-23.1.5-Linux-X64.tar.xz` (sha256 `f72edb0b…c78a`, the one experiment #4 recorded) in 142 s |
| CompCert | 3.18 (`ccomp` and `clightgen` print 3.17) | `vst` opam switch |
| VST, Rocq | 2.17, 9.2.0 | `vst` opam switch |
| emscripten | `emcc` 7.0.0 (`777e6e5d`), its Clang 24.0.0git (`84ba7b37`), Node 24.19.0 | `<cache>/emsdk`; Node is `$EMSDK_NODE`, because the system's `node` is 18.19.1, whose V8 lacks wasm tail calls by default |
| objdump | GNU Binutils 2.42 | system |

- **Clang and GCC 15.** Since GCC 15 was installed, Clang uses `/usr/lib/gcc/x86_64-linux-gnu/15` for its startup files and libgcc, and warns that future releases will choose 13. Every Clang cell passes `--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/13` (plan step 3).
- **Experiment #10's working directory** on the bench host is intact: the pilot's agreement inputs (`out/m2/work/strict/<fam>.{work,code}`), the reference outputs (`out/m1/agree/`), `cata.code` and the reference binaries. Stage 2 uses them in place.

## Timeline

| UTC | Step |
|---|---|
| 09:06:17 | stage 1 starts (cap 2 h, decision D) |
| 09:08:45-09:09:03 | step 3, matrix run 1 on the `const` table (entry 3) |
| 09:11:00-09:11:23 | steps 2 and 3 again on the re-frozen probe |
| 09:12:57-09:34:28 | step 4, proof development |
| 09:38:05-09:39:12 | step 4, clean check and negative control |
| 09:39:12 | stage 1 ends: 0:32:55 of the 2 h cap |
