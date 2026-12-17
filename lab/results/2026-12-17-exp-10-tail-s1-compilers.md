# Experiment #10 follow-up (issue #46), entry 3: compiler matrix (question 2)

**What.** Plan step 3 on the frozen probe (`lab/10-tail-call-dispatch/compilers.sh`). For each compiler and optimisation level the script records:

- `TAIL_GUARANTEED` as that cell's preprocessor sees it;
- calls and indirect jumps in `h_step` and `h_jump`, from `objdump -d` (native) or `wasm-dis` (wasm);
- the stack-depth test: the binary runs `STEP 1; JUMP 0` for 100,000,000 operations and exits 0 on the closed form 50,000,000. Native builds run under `ulimit -s 256` (KiB), wasm builds under Node 24.19.0's default stack.

Three control builds, with a plain return and tail calls turned off, must crash.

**Why.** Question 2 of issue #46: do CompCert, GCC, Clang and emscripten turn the calls into jumps, at which levels, and is it guaranteed? VST's proof says nothing about stack depth, so this test is part of the safety argument (plan, "What is already known").

## Result (run 2, `probe.c` `4e0efc10…6c31`)

A handler passes when it has no call. "Jump" counts indirect jumps (`jmp *`) or wasm `return_call_indirect`. Exit 139 is a segmentation fault.

| Cell | Guaranteed | h_step calls / jumps | h_jump calls / jumps | Exit | ms | Note |
|---|---|---|---|---|---|---|
| `ccomp -O` | 0 | 0 / 1 | 0 / 1 | 0 | 139 | |
| `ccomp -O0` | 0 | 1 / 0 | 1 / 0 | 139 | 1129 | |
| GCC 13.3 `-O0` | 0 | 1 / 0 | 1 / 0 | 139 | 1131 | |
| GCC 13.3 `-O1` | 0 | 1 / 0 | 1 / 0 | 139 | 1130 | |
| GCC 13.3 `-O2` | 0 | 0 / 1 | 0 / 1 | 0 | 152 | |
| GCC 13.3 `-O3` | 0 | 0 / 1 | 0 / 1 | 0 | 148 | |
| GCC 15.2 `-O0` | 1 | 0 / 1 | 0 / 1 | 0 | 287 | |
| GCC 15.2 `-O1` | 1 | 0 / 1 | 0 / 1 | 0 | 144 | |
| GCC 15.2 `-O2` | 1 | 0 / 1 | 0 / 1 | 0 | 150 | |
| GCC 15.2 `-O3` | 1 | 0 / 1 | 0 / 1 | 0 | 138 | |
| Clang 23.1.5 `-O0` | 1 | 0 / 1 | 0 / 1 | 0 | 602 | |
| Clang 23.1.5 `-O1` | 1 | 0 / 1 | 0 / 1 | 0 | 158 | |
| Clang 23.1.5 `-O2` | 1 | 0 / 1 | 0 / 1 | 0 | 163 | |
| Clang 23.1.5 `-O3` | 1 | 0 / 1 | 0 / 1 | 0 | 162 | |
| `emcc -O0` | 0 | 1 / 0 | 1 / 0 | 1 | 58 | emscripten stack overflow (linear-memory stack) |
| `emcc -O0 -mtail-call` | 1 | 0 / 1 | 0 / 1 | 0 | 1944 | |
| `emcc -O2` | 0 | 1 / 0 | 1 / 0 | 1 | 55 | `RangeError: Maximum call stack size exceeded` |
| `emcc -O2 -mtail-call` | 1 | 0 / 1 | 0 / 1 | 0 | 1077 | |
| control: GCC 13.3 `-O2 -fno-optimize-sibling-calls`, plain return | 0 | 1 / 0 | 1 / 0 | 139 | 1130 | crashes, as required |
| control: `ccomp -O -fno-tailcalls` | 0 | 1 / 0 | 1 / 0 | 139 | 1129 | crashes, as required |
| control: `emcc -O2`, plain return | 0 | 1 / 0 | 1 / 0 | 1 | 59 | `RangeError`, as required |

**Answer to question 2.**

- **CompCert 3.18.**
  - `-O` (the default, and what `-O1`/`-O2`/`-O3` mean) turns both dispatches into indirect jumps, and the 100M-operation run fits in 256 KiB of stack.
  - `-O0` and `-fno-tailcalls` do not, and overflow.
  - CompCert states no guarantee to the user, but the pass is proved (`backend/Tailcallproof.v`) and its conditions hold for these handlers: an empty stack block, four register arguments and the same result type.
- **GCC 13.3** has no guarantee. It emits jumps at `-O2` and `-O3` (`-foptimize-sibling-calls`) and overflows at `-O0` and `-O1`.
- **GCC 15.2 and Clang 23.1.5** take `musttail` (`TAIL_GUARANTEED` 1) and emit jumps at every level, `-O0` included.
- **emscripten.**
  - Without `-mtail-call`, `__has_attribute(musttail)` does not hold for wasm32. `tail.h` therefore falls back to a plain `return`, so the build compiles but is not guaranteed, and it overflows at both `-O0` and `-O2`.
  - With `-mtail-call`, both levels emit `return_call_indirect` and pass under Node 24.19.0.
  - The review expected `musttail` without `-mtail-call` to be a compile error. With `tail.h`, it is a silent fallback; the review's "unverified" point is settled by these cells.
- **Each handler keeps its own indirect jump** in every passing cell: no compiler merged the two dispatch tails.

The run times are those of the probe and are not a measurement (decision C puts the only timing in stage 2). The `-O0` and wasm figures are not comparable with the others.

## Run 1 and the re-freeze

Run 1 (09:08:45-09:09:03Z) used the first freeze of `probe.c` (`1aea4fb5…f56c`), in which the table was `handler *const handlers[2]`.

- **Native cells** gave the same result as above.
- **`emcc -O2`** and its plain-return control both exited 0, with `h_step` and `h_jump` absent from the module.
  - LLVM's `-O2` for wasm32 read the `const` table's known contents and replaced `handlers[op]` with direct calls. `h_step`'s self-call became a loop.
  - `wasm-opt` then inlined everything into `main`.
  - The control proved nothing (plan step 3: fix the test first).
- **The fix.** With a non-`const` table (external linkage), the same three wasm builds behave as in run 2: `call_indirect` and an overflow without `-mtail-call`, `return_call_indirect` and a pass with it. This was checked before re-freezing.
- **The re-freeze.** `probe.c` was frozen again before any proof (`effort.tsv`, attempt 2).
- **`compilers.sh`** now flags a handler that is absent from the binary, so a folded-away handler cannot count as passing.

**What this means for the production VM.** A `const` dispatch table whose contents the compiler can see lets LLVM devirtualise the dispatch, at least for wasm32. That can bring the central dispatch back, or remove the handlers altogether. The production VM's table should be non-`const`, or the per-handler jumps should be checked on every target. Native Clang 23.1.5 kept the indirect jumps with the `const` table.

Raw output: `2026-12-17-exp-10-tail-s1-raw/compilers/` (`matrix.tsv`, `disasm/<cell>.txt`, `sources.sha256`) and `compilers-run1-const/`.
