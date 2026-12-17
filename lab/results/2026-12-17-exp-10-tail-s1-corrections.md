# Experiment #10 follow-up (issue #46), entry 5: corrections after the stage 1 review

**What.** Corrections to entries 1-4 of run `s1` from the stage 1 results review (Fable, on issue #46), the three script fixes it asked for, and its three unverified points settled. Entries 1-4 are not edited; where this entry and an earlier one differ, this entry holds.

**Why.** Stage 2 compares its proof cost with stage 1 and with experiment #10's pilot in the same units. The scripts are reused in stage 2.

## Corrections to entries 1-4

1. **Entry 1, scripts.**
   - `provenance.sh` and `frontend.sh` were at `0eb5cb9`.
   - `compilers.sh` was at `0eb5cb9` for run 1 and at `f9b9ca4` for run 2, not `0eb5cb9`. Run 2's "emscripten stack overflow (linear-memory stack)" note exists only in `f9b9ca4`.
2. **Entry 2.** "The results are the same on the first freeze and on the second": the first freeze's `frontend.txt` was not kept. The record of that run is the `invocations.tsv` row of 09:08:40Z.
3. **Entry 3, control `ccomp -O -fno-tailcalls`.** 1130 ms, as in `matrix.tsv`, not 1129.
4. **Entry 3, the re-freeze.**
   - It happened at `f9b9ca4` (09:10:54Z), before run 2 (09:11:06Z) and before the first proof check (09:12:57Z).
   - Steps 2 and 3 ran again on the new freeze (`frontend.txt` and `sources.sha256` carry `4e0efc10`).
   - The table is now a writable global, so `main_pre` gives it with share `Ews`. Plan step 4.5's remark about `Ers` applied to the `const` table and no longer does; the proof uses `Ews`.
5. **Entry 4, clean check.** The recorded `build.log` (09:38:05Z, `build.sh` at `cddd6cf`) says `clightgen` 52 ms, not 50. The other figures stand.
6. **Entry 4, session wall-clock.** The pilot's 1:49:50 (`2026-12-01-exp-10-m2-vst-pilot.md`) runs from the session's start to the end of the clean check. In that unit, step 4 took 27:49: from the end of step 3 (09:11:23Z) to the end of the clean check (09:39:12Z). Entry 4's 21:31 runs from the first development check to the last, and stays as a second figure.
7. **Entry 4, trusted lines.** By experiment #5's convention, as the pilot counts them, the probe has 7:
   - the representation of the C data: `t_op`, `t_ctx`, `t_handler` and `op_rep`, 6 lines at `verif_probe.v:30-36`;
   - the `musttail` `#define` in `probe/tail.h`;
   - `clightgen` counts as toolchain.

   Entry 4 counted only the `#define`.
8. **Entry 4, negative control.** It fails at `verif_probe.v` line 123, in `body_h_step`, at the `forward` over `op = code[pc].opcode`. With `pc + 2`, the next dispatch's index can no longer be shown in range. Entry 4 said "the load of `code[pc]`"; the recorded `negative.log` held no location, and the re-run below does (`vst-rerun-0ecf76b/negative.log`).
9. **Entry 4, `invocations.tsv`.** The 19 scratch-file rows were copied with the input column rewritten to say that `explore.v` was not kept. `vst/invocations.part` keeps the original path.
10. **Entry 4 and its notebook row, the gate.** Steps 2-4 pass, so stage 2 runs (plan gate, first row; decision A). `ccomp -O0`, GCC 13.3 `-O0`/`-O1` and `emcc` without `-mtail-call` failed step 3 without a guarantee, and go to the plan's fallback list.

## Script fixes (`0ecf76b`) and their runs

- **`build.sh`, axiom filter.** `^[A-Za-z_.]+ *:` would skip an assumption whose name contains a digit; it is now `^[^[:space:]:]+ *:`. The pilot's `routes/vst/build.sh:40` has the old pattern.
  - Re-run at 09:52:40Z (`vst-rerun-0ecf76b/`): six axioms, the same as before, and `verif_probe.v` checks in 45.8 s with `clightgen` at 41 ms.
  - The stage 1 claim stands.
- **`build.sh`, negative control.** It now keeps rocq's `File …, line N` line (`grep -B1`). The re-run gives line 123, as in correction 8.
- **`compilers.sh`, per-handler jump.** A handler with no indirect jump of its own is now flagged. Otherwise it could reach a call through a shared stub and still show no call.
  - Run 3 (`compilers-run3/`) has columns 1-9 identical to run 2's.
  - The flag appears exactly on the cells that overflow and on the three controls.
  - The review checked every native `disasm/*.txt` of both runs: no handler has a direct jump to code outside itself.

## Unverified points, settled

- **Which tool devirtualised the `const` table** (entry 3; `probe.c:23-26`; `effort.tsv`).
  - `devirt/devirt.txt` holds `emcc -O2 -c` on the first freeze (`1aea4fb5`), disassembled with `llvm-objdump` before `wasm-opt`.
  - There, `h_step` has two loops and a direct `call 1`, `h_jump` has three loops, and there is no `call_indirect`.
  - So LLVM devirtualised the dispatch, and `wasm-opt` then inlined both handlers into `main`, which is all the linked run-1 module shows.
- **The first freeze's front end** (correction 2): recorded only by the `invocations.tsv` row.
- **`func_ptr'_isptr`** exists in VST 2.17 (`floyd/client_lemmas.v:69`, a `saturate_local` hint). It is how `entailer!` derives `isptr (gv _h_step)` and `isptr (gv _h_jump)` in `body_main`.
