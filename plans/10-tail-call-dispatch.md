# Plan: experiment #10 follow-up, tail-call dispatch probe

Issue: [#46](https://github.com/tarides/maquizcoatl/issues/46) (the
issue body is the reference for scope, questions, decisions and
done-criteria; this plan says how).
Parent: experiment #10, issue #8, plan `plans/10-generated-code.md`,
merged as PR #27. Origin: option 3 of issue #44.

## Decisions folded in

Answered by the maintainer on 2026-12-17, each with the recommended
option:

- **A. Stage 2: (a).** It runs if stage 1 passes.
- **B. GCC 15 or later: (a), amended on 2026-12-17.** Installed with
  apt, system-wide, from the Ubuntu toolchain PPA that the bench host
  already has configured (GCC 15.2.0). The original wording said "in the
  shared cache".
- **C. Timing: (a).** One timing row in stage 2, on `(?:a|aa)+(?:b|c)`.
- **D. Caps: (a).** 2 hours of session wall-clock for stage 1, 6 hours for
  stage 2.

On issue #44, the maintainer did not accept the dispatch gap (option 1)
on 2026-12-17: option 3, this experiment, is pursued now.

## Objective

Find out, before the production VM is written, whether its opcode
handlers can be separate functions that tail-call each other through a
table:

1. in C that `clightgen` accepts;
2. compiled to jumps by the compilers users have;
3. proved in VST;
4. at what proof cost, compared with the `switch` loop (stage 2).

The result is a recommendation on issue #44, not a change to the stack.

## What is already known

Read in the sources on 2026-12-17, not run:

| Fact | Source |
|---|---|
| CompCert's tail-call pass is on by default and proved | CompCert 3.18 `driver/Driver.ml:192`, `driver/Compiler.v:123`, `backend/Tailcallproof.v` |
| It needs an empty stack block in the caller, `tailcall_is_possible` on the signature, and equal result types | `backend/Tailcall.v`, `transf_instr` and `transf_function` |
| The grammar has `RETURN expression? SEMICOLON`, with no attribute before it | `cparser/pre_parser.mly:843` |
| GCC 15 documents `musttail` on `return`, and reports an error if it cannot comply; the GCC 13.3 and 14.2 manuals do not list it | GCC manuals, "Statement Attributes" |

Measured earlier:

- Labels as values are rejected by `clightgen` and `ccomp`
  (`lab/results/2026-12-02-exp-10-m4-raw/threaded-probe/`).
- The `switch` pilot (`lab/results/2026-12-01-exp-10-m2-vst-pilot.md`):
  1:49:50 of session wall-clock (about 35 minutes of it lost to a hung
  command), 653 proof lines (`VmFacts.v` 267, `verif_vm.v` 386), about
  77 checks, and 79.1 s to check `verif_vm.v`.

**Why stack depth needs its own test.** VST's proof is about Clight,
where a call in tail position is an ordinary call, and its guarantee does
not cover stack depth. A build without tail-call elimination would satisfy the
proof and still crash on a long match. The compiler matrix is therefore
part of the safety argument, not a performance check.

## Where things live

As in `plans/10-generated-code.md`:

- **Bench host**, for all proofs, builds and tests. `<cache>` is the
  shared toolchain cache; the `vst` opam switch holds VST 2.17, CompCert
  3.18 and Rocq 9.2.0. Scripts name the switch explicitly and never run
  `opam switch`. `<exp>` is `<bench-workdir>/exp/10-tail-call-dispatch/`.
- **Repository**, branch `exp/10-tail-call-dispatch`,
  `lab/10-tail-call-dispatch/`:
  - `probe/`: `tail.h`, `probe.c`, `main.c`, the spelling variants;
  - `vst/`: `ProbeSpec.v`, `verif_probe.v`, and stage 2's
    `verif_vm_tail.v`;
  - `vm/`: stage 2's `vm_tail.c` and `vm_tail.h`;
  - `driver/`: stage 2's `vmtime_slice.c` (step 7);
  - `compilers.sh` (matrix), `build.sh` (clean proof check),
    `run_tail.py` (step 7's series), `provenance.sh`, `effort.tsv`,
    `invocations.tsv`.

Experiment #10's frozen files are read, never edited. Scripts print no
absolute path, host name or address.

## Tools

| Tool | Version | State |
|---|---|---|
| VST, CompCert, Rocq | 2.17, 3.18, 9.2.0 | installed (`vst` switch) |
| GCC | 13.3.0 | installed (system) |
| GCC with `musttail` | 15.2.0 | to install with apt from the toolchain PPA, through the maintainer-approved sudo proxy (decision B, amended) |
| Clang | 23.1.5 | to unpack into `<cache>/llvm-23.1.5` from the release tarball already in `<cache>/dl`, after checking it against the SHA-256 that experiment #4 recorded (`f72edb0b…c78a`, `lab/results/2026-11-20-exp-04-m4-toolchain.md:45`; full hash in `lab/results/2026-11-21-exp-05-runA-raw/check.txt`). Chosen by the maintainer on 2026-12-17 over re-downloading 21.1.8, which experiment #3 used and the 2026-12-02 cleanup removed |
| emscripten | emsdk in `<cache>` (`emcc`, its Clang 24.0.0git, Node 24.19.0) | installed; `provenance.sh` records the exact versions |

Installing GCC 15 and unpacking LLVM 23.1.5 do not count against the
caps.

## Stage 1: the probe

### Step 1. Provenance and frozen C

`provenance.sh` records the versions. Then write the probe and freeze it
(sha256 in `effort.tsv`) before any proof:

- **Operations:** `STEP a` adds `a` to an accumulator and goes to
  `pc + 1`; `JUMP a` goes to `a`. Every handler first returns the
  accumulator if `fuel` is 0, and otherwise decrements it and executes
  its operation, as `run_spec`'s `O` and `S f` cases do. Fuel 0
  therefore stops at once instead of counting down past 0. The program
  `STEP 1; JUMP 0` runs both handlers alternately for exactly `fuel`
  operations: with fuel 100,000,000, the result is 50,000,000.
- **Handler signature:**
  `unsigned h(struct ctx *c, int pc, unsigned acc, int fuel)`.
  - Constant data goes in `struct ctx`, so the arguments stay in
    registers. Stage 2 needs this: `vm_match` has twelve parameters, and
    x86-64 passes six integer arguments in registers.
  - `struct ctx` is a local of the entry function `run`. That function
    has a stack block and makes an ordinary call; only the handlers must
    have an empty one, so they take no address of a local.
- **Dispatch:** `op = code[pc].opcode; f = handlers[op];` then
  `TAIL_RETURN f(c, pc, acc, fuel);`.
  - `run`'s own first dispatch is a plain `return f(&c, …);`, never
    `TAIL_RETURN`.
  - A `musttail` call ends the lifetime of the caller's locals before the
    call (GCC manual, `musttail`; Clang `MustTailDocs`). Passing `&c`
    through one would read dead stack, and GCC and Clang only warn about
    it.
- **Accumulator:** unsigned, so a long run has no signed overflow and
  VST has no overflow side condition to prove. The postcondition
  returns `Vint (Int.repr (run_spec …))`, which wraps the same way.

### Step 2. Front end (question 1)

Run `clightgen -normalize` and `ccomp -c` on each spelling and keep the
output:

| Variant | Spelling | Expected |
|---|---|---|
| S0 | plain `return f(...);` | accepted |
| S1 | `__attribute__((musttail)) return f(...);` | syntax error |
| S2 | `[[clang::musttail]] return f(...);` | syntax error |
| S3 | `TAIL_RETURN`, from `tail.h` | accepted |

`tail.h` tests, in this order:

1. `__COMPCERT__`: `TAIL_RETURN` is a plain `return`. This test comes
   first because `clightgen` and `ccomp` preprocess with the host's
   `gcc -E`. With GCC 15 installed, `__has_attribute(musttail)` would
   hold there too and put the attribute into the proof's input.
2. `__has_attribute(musttail)`: the attribute.
3. Otherwise, a plain `return`.

`tail.h` also defines `TAIL_GUARANTEED` as 1 in case 2 and 0 otherwise.
`compilers.sh` records it for each cell, so the results say which builds
carry a guarantee. Step 2 checks that `clightgen` defines `__COMPCERT__`,
as CompCert 3.18's `driver/Frontend.ml:38` suggests, since `tail.h`
depends on it.

With S3, the file proved is the file shipped, but Clang and GCC see an
attribute that the proof does not. The attribute becomes one trusted
line, and is recorded as such.

### Step 3. Compiler matrix (question 2)

`compilers.sh` builds the probe for each cell:

| Compiler | Levels | Guarantee |
|---|---|---|
| `ccomp` 3.18 | `-O`, `-O0` | none stated to the user; pass conditions known. `-O0` is expected to fail: it turns the pass off (`driver/Driver.ml:253`, `:306`) |
| GCC 13.3 | `-O0`, `-O1`, `-O2`, `-O3` | none |
| GCC 15 or later | same | `musttail` |
| Clang 23.1.5 | same | `musttail` |
| `emcc` (emsdk) | `-O0`, `-O2`, each with and without `-mtail-call` | `musttail`, if it compiles |

Build flags fixed for every cell:

- **`ccomp`.** `-O1`, `-O2` and `-O3` are synonyms of `-O`
  (`driver/Driver.ml:189`), so `-O` and `-O0` cover CompCert.
- **GCC 15.** Builds pass `-Werror=musttail-local-addr`, so that a
  `musttail` call that passes the address of a local fails to compile
  instead of warning.
- **Clang 23.1.5.** Builds pass
  `--gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/13`. Since GCC 15 was
  installed, Clang picks GCC 15's directory for its startup files and
  libgcc, and warns that future releases will choose GCC 13's. Pinning it
  keeps the cells stable whatever other GCC packages are present.

For each cell:

1. **Disassembly.** In each handler, count calls, indirect jumps, and
   jumps to shared code. A handler passes if it has no call on its
   dispatch path. Whether each handler keeps its *own* indirect jump is
   recorded separately: a compiler may merge identical tails, which is
   safe but loses the benefit to branch prediction.
2. **Stack-depth test.** Run 100,000,000 dispatches under `ulimit -s 256`
   (KiB) and compare the result with the closed form.
3. **Controls.** The same test on `gcc -O2 -fno-optimize-sibling-calls`
   and `ccomp -fno-tailcalls`, with plain `return`, must crash. If a
   control passes, the test proves nothing and is fixed first.

For `emcc`, emscripten is one of the default build's compilers, so its
cells are part of the safety argument, like the native ones:

- record whether each build is accepted;
- inspect the disassembly (`wasm-objdump` or `wasm-dis`) for
  `return_call_indirect` in place of `call_indirect`;
- run the stack-depth test under emsdk's Node, with V8's default stack
  size;
- as the control, use the `-O2` build without `-mtail-call` and with
  plain `return`, which must fail with a stack overflow
  (`RangeError: Maximum call stack size exceeded`).

### Step 4. VST proof (question 3)

`ProbeSpec.v` defines `run_spec : list op -> nat -> Z -> nat -> Z`, the
pure interpreter. Then, in order:

1. **One specification shared by both handlers:** given the context, the
   code array and the table, the handler returns
   `run_spec code pc acc fuel` and leaves memory unchanged.
   - The precondition requires each opcode to be 0 or 1, each jump
     target to be in range, and no `STEP` in the last slot. The dispatch
     has no `pc < n` check, so a final `STEP` would read past the code.
     This is the kind of precondition issue #43 describes for the
     production VM.
   - `h_step_spec` and `h_jump_spec` are both instances of one
     parameterised definition.
2. **The table:** the precondition holds
   `data_at sh (tarray (tptr t_handler) 2) [gv _h_step; gv _h_jump] (gv _handlers)`,
   with `GLOBALS(gv)`. Here `t_handler` is the handlers' Clight
   function type.
   - It does not carry `func_ptr` facts. A precondition holding
     `func_ptr handler_spec` would make `handler_spec` refer to itself,
     which Rocq rejects without a step-indexed fixpoint.
3. **Each handler body:** after loading `f`, a case split on the opcode
   identifies `f` as `gv _h_step` or `gv _h_jump`.
   - `make_func_ptr` (VST 2.17, `floyd/forward.v:4111`) then produces
     the callee's `func_ptr` from `Gprog`, and `forward_call` goes
     through it.
   - Both handlers are in `Gprog`, so the mutual recursion is handled
     by `semax_func`. No induction is expected: VST proves partial
     correctness.
4. **The entry function `run`**, with its local `struct ctx`.
5. **The table's initialisation:** a `main` whose proof gets the table's
   `data_at` from the program's initial data, so that it is established
   and not assumed.
   - VST turns each `Init_addrof` entry into the `gv` of its symbol
     (`floyd/globals_lemmas.v:207`), which is the form step 4.2 uses.
   - `start_function` leaves these as separate `mapsto`s; it does not
     assemble the array's `data_at`. VST's `progs64/verif_object.v`
     (`body_main`, l.269-280) does that by hand, and that recipe is
     followed here:
     1. `gather_SEP` the `mapsto`s;
     2. `replace_SEP` them with the `data_at`;
     3. prove the replacement with `split2_data_at_Tarray` and
        `data_at_singleton_array_eq` (in place of that file's
        `unfold_data_at`), then `mapsto_field_at`, `field_at_data_at`,
        `field_compatible_field_address` and `isptr_offset_val_zero`.
   - A `const` table gives the share `Ers`, which `readable_share sh`
     covers.
   - Without this step, question 3 is only partly answered.

**Checks:** `build.sh` refuses `admit`, `Admitted`, `Axiom`, `Parameter`
and `Hypothesis`, and `Print Assumptions` may list only VST's six
standard axioms. As a negative control, a copy of the probe with
`pc + 2` in `STEP` must fail the same proof.

### Gate after stage 1

| Outcome | Next |
|---|---|
| Steps 2-4 pass | stage 2 (decision A) |
| Proof closed, but a compiler without a guarantee fails step 3 | stage 2 continues; that compiler goes to the fallback list below |
| `ccomp -O` does not emit jumps | stop and report: the optional CompCert build would be unsafe |
| Proof not closed at the cap | stop and record the state. If a VST obstacle is identified, name it and recommend `switch`. If the proof is merely unfinished, ask on the issue whether to extend the cap, with no recommendation |

## Stage 2: the pilot slice (decision A)

### Step 5. `vm_tail.c`

Experiment #10's slice, `lab/10-generated-code/vm/vm.c`, with the same
`vm_match` signature and results:

- Handlers `h_str`, `h_push`, `h_jump`, `h_end` and `h_fail`, with the
  signature `(struct vm_ctx *c, int pc, int pos, int sp, int retries)`:
  five arguments, all in registers.
- **Bounds check.** Every dispatch, including the first one in
  `vm_match`, checks `pc < c->ncode` before reading `code[pc]`, and
  tail-calls `h_fail` otherwise.
- **`h_fail`.** A failed `STR` and a `pc` outside the code tail-call
  `h_fail`, which does, in `vm.c`'s order (`vm.c:82-90`):
  1. `retries = retries + 1`;
  2. if `retries >= retry_limit`, return -17;
  3. if `sp == 0`, return -1;
  4. pop `pc` and `pos`;
  5. dispatch.
- **First dispatch.** `vm_match` owns the `struct vm_ctx` and passes its
  address, so its first dispatch is a plain `return`, never
  `TAIL_RETURN`, for the reason given in step 1.
- Unused opcodes in 0-9 map to `h_fail`, as `default` does in the
  `switch`. An opcode outside 0-9 would read outside the table, but the
  pilot's precondition already excludes it, so no range check is added.
  - `decode pool code = Some cs` admits only opcodes 0-9
    (`decode_op`, `Spec.v`), and `Forall slice_instr cs` narrows them to
    0, 1, 2, 3 and 9 (`routes/vst/verif_vm.v`, `vm_match_spec`).
  - Mapping 4-8 to `h_fail` therefore matters only for agreement with
    `vm.c` on inputs outside the precondition.

The file is frozen before its proof. It then runs the pilot's agreement
inputs through `driver/vmcheck.c`, next to `vm.c`; any difference stops
the stage. Step 3's matrix is run on it too.

- **Stack-depth input.** For `vm_tail.c`, step 3's stack-depth test
  runs `vmtime_slice cata` on the step 7 pattern's pid at n = 4096,
  under `ulimit -s 256`.
  - That search stops at the 10,000,000-retry limit
    (`driver/vmtime.c:37`), so it makes at least 10,000,000 dispatches.
  - The driver's own frames and its `malloc`'d 2^20-entry backtrack
    stack (`vmtime.c:38`) are not on the C stack.
  - It uses the same two controls as step 3.

- **Driver.** `vmcheck.c` already includes the slice header `vm.h`. It
  is linked against `vm_tail.c` from experiment #10's directory, which
  stays unedited; a copy goes in `driver/` only if a change is needed.
- **Inputs.** The pilot's inputs, `out/m2/work/strict/<fam>.{work,code}`
  for jq, php, vscode and longphp, exist only on the bench host, and
  milestone 2 logged no `vmcheck` command line.
  - Step 5 uses them where they are, after checking their sha256 against
    the copies `vm.c` agreed on (80,293 slice calls,
    `lab/results/2026-12-01-exp-10-m2-p0-p1.md`).
  - If they are gone, step 5 regenerates them with experiment #10's
    `run10.py prepare`.
  - Either way, the exact commands go in `invocations.tsv`.

### Step 6. Proof and cost (question 4)

`vm_match` is proved against the pilot's postcondition,
`vm_post_slice` (`lab/10-generated-code/vm/rocq/Spec.v`), reusing
`VmFacts.v` unchanged. The same units are recorded: session wall-clock,
checks and failing checks, proof lines, clean-check time, trusted lines
and axioms.

**Comparison.** Proof lines and check time are compared with
`verif_vm.v` alone (386 lines, 79.1 s), since `VmFacts.v` is reused. The
pilot's wall-clock includes writing `VmFacts.v`, and this proof comes
second, so both favour the tail-call version. The report says so.

One figure is specific to this shape: the check time per handler. The
full `switch` proof is a single lemma that takes 611 s to check
(`lab/results/2026-12-02-exp-10-m3-vst-full.md`). Separate handler
lemmas can be checked one at a time, which may matter more for the
production VM than the total.

### Step 7. One timing row (decision C)

`(?:a|aa)+(?:b|c)` on experiment #10's inputs, with the `cata` protocol
of `run10.py`: the four VM columns below, `noopt-switch` and
`noopt-threaded` in one interleaved series, 10 runs, on an idle cache
complex.

**Slice check.** The bytecode for this pattern was never committed, and
the strict tier admits opcodes 4-8. Step 7 therefore dumps the pattern's
entries from `cata.code`, as produced by experiment #10's `prepare`, and
checks that they use only opcodes 0, 1, 2, 3 and 9. The check runs on
each family's pid (jq, php, vscode), since each family has its own pid
and bytecode. A family whose bytecode leaves the slice is dropped from
the row, and the reason recorded.

**Harness.** Copies are needed because experiment #10's files are frozen
and do not fit the slice as they are:

- **Timing driver.** `driver/vmtime.c` includes `vm_full.h`, whose
  `struct vm_entry` has four `int` fields; the slice's `vm.h` has two.
  `driver/vmtime_slice.c` is a copy built against `vm.h`, for both
  `vm.c` and `vm_tail.c`.
- **Series runner.** `run10.py` hard-codes its patterns (`CATA_PATTERNS`,
  l.67) and its columns (`VMCOLUMNS`, l.72-78). `run_tail.py` is a copy
  in which:
  - `CATA_PATTERNS` shrinks to this pattern, while `CATA_FAMILIES` and
    the pid numbering of `prepare` stay as they are;
  - `VMCOLUMNS` gets the four VM columns below, and the series also runs
    `noopt-switch` and `noopt-threaded`;
  - the shuffle, logging and 60 s timeout are unchanged.
- **Summaries.** `summarise.py` hard-codes its VM columns (`VMS`, l.31),
  and its `cata()` filters on them, so it would print no tail column.
  `run_tail.py`'s `summary` works with the extended `VMCOLUMNS`, and the
  script carries a copy of `summarise.py`'s `cata()` with `VMS` set to
  the four VM columns.

The builds keep the compiler fixed, so that the row measures the
dispatch and not a compiler change. All four are at `-O3 -DNDEBUG`, the
flags of milestone 4's `vst-gcc` column:

| Column | File | Compiler |
|---|---|---|
| `vm-slice-gcc13` | `vm.c` | GCC 13.3.0 |
| `vm-tail-gcc13` | `vm_tail.c` | GCC 13.3.0 |
| `vm-slice-gcc15` | `vm.c` | GCC 15.2.0 |
| `vm-tail-gcc15` | `vm_tail.c` | GCC 15.2.0, where `TAIL_RETURN` carries `musttail` |

GCC 13.3 has no guarantee for `vm_tail.c`. Its timing counts only if
step 3's disassembly check passed for that build.

This is one pattern on one machine. It shows whether the benefit exists,
not its size on real workloads.

## Fallback for compilers without a guarantee

The experiment does not choose one, but the report lists the cost of
each, for the decision on issue #44:

- **Refuse to build** without `musttail`: safe, but excludes GCC before
  15.
- **Rely on `-O2`:** works only where the optimiser cooperates, so a
  debug build can overflow the stack.
- **Trampoline:** handlers return to a loop instead of calling. Safe
  everywhere, but every dispatch goes through one branch again, and the
  handlers need a second form of proof.
- **Ship the `switch` VM as well:** safe everywhere, but two VMs to prove
  and maintain.

If every fallback is judged too costly, the recommendation is `switch`,
whatever stage 1 shows.

## Budget and stop rules

- Caps in session wall-clock (decision D): stage 1, 2 hours; stage 2, 6
  hours. Waiting for decisions, installing GCC 15 and unpacking LLVM
  23.1.5 do not count.
- At a cap, work stops and the state is recorded as it is.
- A question not covered by decisions A-D is raised on the issue, not
  answered during the run.

## Outputs

- `lab/10-tail-call-dispatch/`.
- Notebook entries under "Experiment #10" in `lab/notebook.md`, with
  results in `lab/results/<date>-exp-10-tail-*`: provenance, front end,
  compiler matrix, probe proof, then stage 2's proof and timing.
- A row in `docs/experiments.md`.
- The `e10` row of the experiments dashboard (store collection
  `data/team/experiments`). It is at stage `done` and does not mention
  issue #46:
  - when the run starts, its stage and note say that the follow-up is
    running;
  - when the run ends, the note gives the result.
- A summary comment on issue #44 with the recommendation, after the
  maintainer's review; then draft PR #47 leaves draft.

## Done-criteria mapping

| Criterion (issue) | Step |
|---|---|
| Each spelling, with both tools' output | 2 |
| Jumps or calls, stack-depth test, control | 3 |
| Probe proved, or the obstacle recorded | 4 |
| Stage 2 cost and agreement | 5, 6 |
| Recommendation on issue #44 | after the gate, or after step 7 |

## Risks

- **A small probe flatters the proof.** Two handlers share one simple
  specification. Stage 2 exists for this reason, and even it covers only
  five operations.
- **The table's initialisation** may be the hard part of the proof
  (step 4.5). It is attempted inside stage 1's cap, not postponed.
- **Compiler results are per version and target.** The matrix covers
  x86-64 and `wasm32` through emscripten under Node. ARM is not tested.
- **Instrumented builds** (sanitizers, coverage, profiling) can add code
  after a call. They are not in the matrix; the report lists them as
  untested.
- **MSVC** is not tested. It is not among the compilers `CLAUDE.md`
  names for the default build.
