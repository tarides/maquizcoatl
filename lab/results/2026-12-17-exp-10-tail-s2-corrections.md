# Experiment #10 follow-up (issue #46), entry 10: corrections after the stage 2 review

**What.** Corrections to entries 6-9 of run `s2`, from the stage 2 results review (Fable, on issue #46), with the reruns of the fixed scripts (`5ff1a4e`) and the review's unverified points settled. Entries 6-9 are not edited; where this entry and an earlier one differ, this entry holds.

**Why.** The recommendation on issue #44 quotes these figures.

## Corrections to entries 6-9

1. **Entry 6, lost time.**
   - The unlogged gap in the development checks runs from 11:16:53Z to 13:12:21Z, 1:55.
   - About 15 minutes of it went to writing `run_tail.py` (committed in `42f5d5e`).
   - The rest, about 1:40, is the time lost to the runaway checks.
   - `build_tail.sh` was written after the gap.
2. **Entry 7, agreement.**
   - **The `vm.c` side.** "Equal to `vm.c`" compared against a stored `out/m2/vmcheck/<fam>.vm` that no logged command produced. The rerun (`agree-r2/`) builds `vmcheck` with `vm.c` in the same run and compares the outputs directly: `vm_tail.c`, built by GCC 13.3 and 15.2, equals `vm.c` on all four families. The stored `<fam>.vm` files also equal that fresh output, which settles their provenance.
   - **The Oniguruma side.** It is milestone 1's per-position `onig_match_with_param` column of the `onig-threaded` build (`<fam>.ref`, `2026-12-01-exp-10-m2-p0-p1.md:31-34`), not a search.
   - **The inputs' hashes.** Milestone 2 recorded none, so the plan's "checked against the copies `vm.c` agreed on" is not possible. `agree.txt` records them for the first time.
3. **Entry 7, `h_fail`.**
   - "It has no indirect jump of its own in the passing cells" is wrong. `h_fail` keeps its own indirect jump for the dispatch after the pop, in every passing cell.
   - Its self-call is a direct `jmp h_fail` (`ccomp -O`) or a loop inside `h_fail` (GCC, Clang).
   - `slice.sh` no longer exempts `h_fail` from the jump check. The rerun (`cells-r2/`) has `h_fail_ijmp` = 1 in every passing cell, and its columns otherwise equal entry 7's.
4. **Entry 7, the slice check.**
   - It had no recorded output. `run_tail.py slicecheck` now records it (`timing/slicecheck.txt`).
   - For jq (pid 1), php (pid 3) and vscode (pid 5), the opcodes are `1 0 2 0 1 1 0 2 0 2 1 0 2 0 9`, all in the slice.
5. **Entry 8, milestone 4's figures.**
   - "Milestone 4's ×0.49-0.66" mixed routes. The VST/GCC column (`vm_full.c`) was ×0.66 of `noopt-threaded` on this pattern and ×0.58 on the capturing one (`2026-12-02-exp-10-m4-raw/ratios.md:147-148`); 0.49-0.55 are Pulse's.
   - Same reference, same pattern: the full VM was at ×0.66 and the slice's `vm.c` is at ×1.12. The full VM's gap on this pattern therefore comes from something other than `switch` dispatch over the slice's operations.
6. **Entry 8, the dispatch reading.**
   - **Where the evidence is.** The disassembly is now kept: `timing/vm-tail-gcc15.disasm.txt` and `timing/vm-slice-gcc15.disasm.txt`, the GCC 15 `-O3` objects of the timing row. `cells/disasm/gcc15-O3.txt` is the same `vm_tail.c` build.
   - **`vm_tail.c`'s `h_jump`.** Each dispatch reloads `c->code` (`(%rdi)`) and `c->ncode` (`0x8(%rdi)`), loads the opcode and the table entry, and ends in `jmp *%rax`. `h_fail`'s pop loop is inlined.
   - **`vm.c`'s `vm_match`.** It keeps `code` in `%rbx` and `ncode` in `%r11d` across iterations. It compiles the five-case `switch` as a chain of compares and conditional branches (`cmp $0x2`, `jg`, `test`, `cmp $0x1`), not as a jump table, so on the slice it has no indirect jump at all.
   - **What the row compares, then.** Tail calls (one indirect jump per handler) against a branch tree that predicts well on this pattern. It does not compare them with the single shared indirect jump of a `switch` compiled to a jump table, which is the case of issue #44 (experiment #10, milestone 4, T3: the full VM's `switch` is one jump table).
   - **Not measured:** how much of the ×0.64-0.67 is the reloads and how much the calls.
7. **Entry 9, trusted lines.**
   - The stage 1 kind is fourteen lines, not seven: 10 (data representation) + 3 (`ctx_val`) + 1 (`#define`).
   - With the table's 5 lines, that makes 19.
   - `handlers_ptr` (`verif_vm_tail.v:54-56`) is a precondition, and is not counted, like `vm_ok`'s bounds.
8. **Entry 9, session wall-clock in the pilot's unit.**
   - From the end of step 3 (10:02:24Z) to the end of the first clean check run, which the monitor saw finished between 13:34 and 13:36Z: about 3:33, of which about 1:40 was lost. That leaves about 1:53 of work.
   - The pilot: 1:49:50, of which about 35 min was lost. That leaves about 1:15 of work, and that included writing `VmFacts.v`.
9. **Entry 9, longest lemma.** For the pilot, 79.1 s is `verif_vm.v`'s file time, for five lemmas; no per-lemma time was recorded. Read "at most 79.1 s (file time)".
10. **Entry 9, the push control.** "Raises its own side goal" was not observed; `negative.log` shows only the `rewrite` that finds nothing at line 535. The control fails at that `rewrite`.
11. **`invocations.tsv`.** The two rows of 13:28:13Z and 13:28:03Z were out of time order; they are swapped.

## Negative controls, and one that fails at the obligation

| Control | Mutant | Where the proof fails | What it shows |
|---|---|---|---|
| `retry` | `h_fail` tests `retries > lim` | line 422, "No such goal" | The retry branch becomes unreachable (`rt < lim`), `entailer!` closes it, and the script diverges. |
| `push` | `h_push` stores `pos + 1` | line 535, a `rewrite` finds nothing | A script divergence after the store. |
| `cap` (review fix 1, `5ff1a4e`) | `h_push` tests `sp > cap` | line 509, "No such goal" | Like `retry`: `sp > cap` contradicts `Zlength l + Zlength junk = cap`, and the stack-limit branch becomes unreachable. The review expected the failure at the `destruct junk` step; it comes earlier. |
| `end`, first form (`f05858d`) | `h_end` returns `pos - start + 1` | line 310, at the return's side goal | A real obligation, but not the result's: `pos - start + 1` can overflow when `pos` is `INT_MAX` and `start` is 0. |
| `end` (`a39f3dc`) | `h_end` returns `start - pos` | line 312: `post_match` cannot close `vm_post_slice … (pos - start) /\ Vint (Int.repr (start - pos)) = Vint (Int.repr (pos - start))` (`vst-neg-end/unify.txt`) | **The obligation itself:** the returned value must be the match length that `vm_post_slice` states. |

A mutant that makes a branch unreachable fails at a script divergence, because `entailer!` closes the dead branch and the next tactic finds no goal. The `end` mutant keeps every branch reachable and fails at the specification. `build_tail.sh` runs all four; `T46_NEG_ONLY=end` runs the last one alone, against the last clean directory.

## Clean check, third run

`build_tail.sh` at `5ff1a4e` (13:58-14:09Z, `vst-r3/`):

- `verif_vm_tail.v` 272.7 s;
- `Print Assumptions` 46.4 s, VST's six axioms for each of the six lemmas;
- the `retry`, `push` and `cap` controls fail as above.

The `end` control ran at `f05858d` (`vst-neg-end-plus1/`) and at `a39f3dc` (`vst-neg-end/`).
