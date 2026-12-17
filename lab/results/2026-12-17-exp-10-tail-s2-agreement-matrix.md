# Experiment #10 follow-up (issue #46), entry 7: vm_tail.c, agreement and compiler matrix

**What.** Plan step 5:

- `vm/vm_tail.c`, the pilot slice (`STR`, `PUSH`, `JUMP`, `FAIL`, `END`) with tail-call dispatch;
- its agreement with `vm.c` and Oniguruma on the pilot's inputs (`slice.sh agree`);
- step 3's matrix run on it (`slice.sh cells`).

Also the slice check that step 7 requires.

**Why.** Stage 2 has to show that the same VM, written as handlers, gives the same results and keeps the stage 1 compiler behaviour before its proof cost and speed are compared.

## vm_tail.c

- **Interface.** It uses experiment #10's `vm.h` unchanged, with the same `vm_match` signature and results, so no `vm_tail.h` was needed (the plan listed one).
- **Context.** `struct vm_ctx` holds the nine values that are constant during a match.
- **Handlers.** Each has the signature `(struct vm_ctx *c, int pc, int pos, int sp, int retries)`: five arguments, all in registers on x86-64.
- **Dispatch.** Every dispatch checks `pc < c->ncode` and tail-calls `h_fail` otherwise. It then reads the opcode and tail-calls `vm_handlers[op]` with `TAIL_RETURN`.
- **`h_fail`** follows `vm.c:82-90` in order:
  1. `retries + 1`;
  2. -17 at the retry limit;
  3. -1 on an empty stack;
  4. pop, then dispatch.
- **Opcodes 4-8** map to `h_fail`, as `vm.c`'s `default` does.
- **The first dispatch.** `vm_match` builds the context in a local and makes its first dispatch with a plain call. A `musttail` call would end the local's lifetime first.
- **The table** is not `const` (stage 1, entry 3).

## Agreement (step 5)

The pilot's inputs (jq, php, vscode, long PHP; sha256 in `agree/agree.txt`) are run through experiment #10's `driver/vmcheck.c`, unedited, linked with `vm_tail.c`. There are two builds, GCC 13.3.0 and GCC 15.2.0, both at `-O3 -DNDEBUG`.

| Workload | Slice patterns | Slice calls | Equal to `vm.c` (`<fam>.vm`) | Equal to Oniguruma (`<fam>.ref`, slice calls) |
|---|---:|---:|---|---|
| jq | 7 of 10 | 49 | yes, both builds | yes, both builds |
| PHP | 21 of 24 | 65 | yes | yes |
| VS Code | 235 of 374 | 80,169 | yes | yes |
| long PHP | 1 of 1 | 10 | yes | yes |

All 80,293 slice calls are byte-identical. The first comparison (10:01:36Z) put the whole `<fam>.ref` file against the output and reported three families as different. `<fam>.ref` holds every call, while the pilot's comparison kept the slice's calls listed in `<fam>.cids`. `slice.sh` was fixed to compare the same way (`3cce57f`) before the run recorded here.

## Compiler matrix on vm_tail.c (step 3)

**The test.** Disassembly of the four dispatching handlers, then the stack-depth test:

- `driver/vmtime_slice.c`'s `cata` on the step 7 pattern (pid 1) at n = 4096, under `ulimit -s 256`;
- this runs one `vm_match` until the 10,000,000-retry limit, so at least 10,000,000 dispatches;
- the reference is `vm.c` built by GCC 13.3 at `-O3`: `n=4096 result=-17 outcome=limit`.

| Cells | Each dispatching handler | Stack-depth test |
|---|---|---|
| `ccomp -O`; GCC 15.2 and Clang 23.1.5 at `-O0`…`-O3`; GCC 13.3 at `-O2`, `-O3` | no call, own indirect jump (one, or two where the compiler duplicated the dispatch tail) | same result as `vm.c` |
| `ccomp -O0`; GCC 13.3 at `-O0`, `-O1` | calls, no indirect jump | segmentation fault (exit 139) |
| controls: GCC 13.3 `-O2 -fno-optimize-sibling-calls` with plain return; `ccomp -O -fno-tailcalls` | calls | segmentation fault, as required |
| `emcc -O0`, `-O2` without `-mtail-call` | `call_indirect`, no `return_call` | not run |
| `emcc -O0`, `-O2` with `-mtail-call` | `return_call_indirect` and `return_call` only | not run |

The emscripten cells are compiled and disassembled only. Running them needs libonig compiled for wasm, which the plan did not provide; stage 1's probe ran under Node (entry 3).

**`h_fail`.** Its only self-call is a direct tail call (`jmp h_fail`, or `return_call`), so it has no indirect jump of its own in the passing cells and is not flagged.

The result matches stage 1: the slice behaves as the probe did.

## Slice check for step 7

In milestone 2's `cata.code`, the pattern `(?:a|aa)+(?:b|c)` has pids 1 (jq), 3 (php) and 5 (vscode). All three use only opcodes 1, 0, 2 and 9 (`PUSH`, `STR`, `JUMP`, `END`), so all three families stay in the timing row. The capturing variant `(a|aa)+(b|c)` (pids 0, 2 and 4) uses opcodes 4-6 and is not part of the row.

Raw output: `2026-12-17-exp-10-tail-s2-raw/agree/` and `cells/` (`matrix.tsv`, `disasm/`, `reference.txt`, `sources.sha256`).
