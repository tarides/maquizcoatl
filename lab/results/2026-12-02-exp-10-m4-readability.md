# Experiment #10, milestone 4, run `m4`, entry 6: T6, readability review of the three shipped C VMs

**What.** Plan step T6: a reader who did not write the proofs reviews
each shipped C VM against the plan's fixed checklist (names against
Oniguruma's opcodes, one `case` per opcode, generated temporaries, lines
and functions, mapping five crash lines back to the source, annotations
left, shipped against proved). The plan records the findings and does
not score them.

**Who and when.** An independent Claude Code agent (Opus 5.5), started
in a fresh context with only the checklist and the file locations: it
had not seen the proofs being written, the notebook or the plan, and it
was told not to read `lab/results/`, `lab/notebook.md`, `plans/` or any
`.md` other than `vm/DESIGN.md`. It worked on the workstation, on a
read-only worktree of this branch at `295a319`, from 15:19:26Z to
15:28:37Z on 2026-12-02. The harness refused its own write of the
report, so the coordinating session saved its returned text unchanged,
adding one parenthetical that says so. The untracked files it saw
appear during the review (`run10.py` changes, `driver/vmtime.c`,
`vm/m4.sh`, `routes/pulse/brittle.sh`, `summarise.py`) are this run's
T4 and T5 files, written by the session running T1-T5 at the same time;
the reader reviewed none of them.

**Files.** `2026-12-02-exp-10-m4-raw/t6/`: `report.md` (the report as
returned), the reader's scripts (`count_lines.py`, `count_temps.py`,
`opcode_values.py`, `sample_lines.py`), their outputs
(`temps_*.tsv`) and the operand probe `cc/group0.c` (finding 5). The
report's "Method" section names its working directory
`scratchpad/m4-t6/`; those files are the ones in `t6/`. Compiled
objects and binaries were not kept.

**About the mapping times.** As the report says, they measure an LLM
reader that had already read all three files and the `.fst`, and are
lower bounds for a cold reading, not comparable with a human's.

## Maintainer decisions on the reader's "Decisions" A-D (2026-12-02)

The maintainer agreed with the reader's recommendations:

- **A:** `vm_full.c` and `vm_full.h` stay frozen as the experiment's
  evidence. Findings 3 (the header part), 4 and 6 apply to the
  production VM, not to experiment #10. Finding 16 (the wording of
  `DESIGN.md:10`) falls under A as well: recorded, not edited.
- **B:** the production VM checks operands outside the proved
  precondition (finding 5). That is a change to the production design
  and its proofs, outside experiment #10.
- **C:** each back-end item (findings 7, 8, 9, 11, 14) is first checked
  against the current KaRaMeL and F\* heads. Whether to report it
  upstream or document it is decided after that check, and is not part
  of this run.
- **D:** `VmPulse.fst` is not renamed in experiment #10. Finding 10
  applies to a production Pulse source.

No file was changed for them in this run.

## Notes from the run's session (separate from the findings)

These check three claims of the report against evidence. The findings
below are left as the reader wrote them.

1. **Finding 15, experiment #9's files on this branch.** Confirmed:
   `git ls-tree -r origin/exp/10-generated-code` lists no file under
   `lab/09-representative-proof/`. The branch forks from `main` at
   `88bbb8b`, which predates experiment #9's merge, and `main` is not an
   ancestor of the branch. The scripts read experiment #9's files from
   `main` instead: `routes/vst/full/build.sh:20` and `vm/m4.sh regen`
   with `git show origin/main:lab/09-representative-proof/...`,
   `routes/pulse/brittle.sh` the same way, and `routes/pulse/build.sh`
   from a `src/e09/` copy taken from `main` at `cdb0c14` (run `m3`, entry
   2; same sha256 `e8597152…` and `e1b0bbdb…` as `main` today, entry 1).
   `plans/10-generated-code.md`, cited by `vm_full.c:1-2`, is on this
   branch, not on `main`, as the finding says.
2. **Finding 1, "F\* was not available locally".** A local F\* build
   exists on the workstation (master `6e901139c6` plus the FStar#4933
   commit, at `27af782b68`); the reader was not told about it. The
   finding's unverified part was settled on the bench host with the
   versions that produced the shipped C (`t6-check/help.txt`):
   `krml -help` at `3384ecaf` lists no `#line` or source-location
   option, and `fstar.exe --help` (2026.11.15) lists none either. Its
   one comment option, `--custard_line_comments`, prints the comments
   that stand as statements as `//` comments; it does not emit source
   locations.
3. **"No digest of `Custard.h` is recorded"** (sections 2.7 and 3.7,
   finding 13). The header digests were recorded, but not in
   `invocations.tsv`: run `m3`'s Pulse build prints them
   (`2026-12-01-exp-10-m3-raw/pulse/build.log:27,29`: KaRaMeL
   `975738ee…`, direct `eb86dcf1…`). This run also records them in
   `invocations.tsv` (the T1 interface-check rows) and in
   `regen.txt`. The finding's other points stand: the copy from the
   build directory to `gen/` is not in `build.sh`, and the KaRaMeL
   banner says `F* version: <unknown>`.

---

# Experiment #10, T6: readability review of the three shipped VMs

- Review start (UTC): 2026-12-02T15:19:26Z
- Review end (UTC): 2026-12-02T15:28:37Z
- Reader: an independent Claude agent (Opus 5.5) that wrote none of the code or proofs.
- Read:
  - the three C files and their headers;
  - `lab/10-generated-code/vm/DESIGN.md`;
  - `routes/pulse/VmPulse.fst` and `VmTypes.fst`;
  - the route build scripts `routes/pulse/build.sh` and `routes/vst/full/build.sh`;
  - `routes/pulse/TRUSTED` and `abi_check.c`;
  - `classify/classify.py`, for the opcode mapping only;
  - the digest columns of `effort.tsv` and `invocations.tsv`, by grepping for sha256 values.
- Not read: `lab/results/`, `lab/notebook.md`, `plans/`, or any other `.md`.
- Tree reviewed: the experiment #10 worktree at commit `295a319`, detached. `run10.py` was locally modified, and `driver/vmtime.c` and `vm/m4.sh` were untracked; I reviewed none of these. During the review, two more untracked files appeared that were not made by this reviewer: `routes/pulse/brittle.sh` and `summarise.py`. The reviewer modified nothing.
- Paths are relative to the repository root, and `W` stands for `lab/10-generated-code`.

(Saved by the parent session from the reader's returned text: the harness refused the reader's own write of this file. Content unchanged.)

Files and digests (sha256):

| file | sha256 |
|---|---|
| `W/vm/vm_full.c` | `6f1fe45288f9d42fd93d92c40586c3e0804a9ede302670cdd2456b8d4c29f6e4` |
| `W/vm/vm_full.h` | `0bd094ee7420b70334a7eca22244c85236cc496753b96d9765f421a1f0a7237d` |
| `W/routes/pulse/gen/krml/Custard.c` | `c2ebe49408bc89ef901a5b01d606baa849879d1bd300be321ec3b5a17548874d` |
| `W/routes/pulse/gen/krml/Custard.h` | `975738eef6ef3fb8f83ed0fc305a06e76ed1f74f73a25e774fbaaf3569ea705c` |
| `W/routes/pulse/gen/direct/Custard.c` | `9ef1b7eee41803183bf7d080e9d0ab8ae5e2fdefa852a7eae657cb3d02aa8b98` |
| `W/routes/pulse/gen/direct/Custard.h` | `eb86dcf112d6d8d85b2cf523ba0afeb755eedbe2e45e206749abfd91f1c1d7d3` |
| `W/routes/pulse/VmPulse.fst` | `31fb904d2b104d231032b21f40ae0e084fb3879d367055d7020a57a31bf59970` |

Upstream opcode facts used by item 1 for all three files come from `upstream/src/regint.h:496`, the `enum OpCode`:
- `OP_FINISH = 0` and `OP_END = 1` (`regint.h:497-498`);
- `OP_STR_1`..`OP_STR_5` and `OP_STR_N` (`:499-504`);
- `OP_MEM_START` and `OP_MEM_START_PUSH` (`:552-553`);
- `OP_MEM_END` (`:558`);
- `OP_FAIL`, `OP_JUMP` and `OP_PUSH` (`:562-564`);
- `OP_EMPTY_CHECK_START` and `OP_EMPTY_CHECK_END` (`:576-577`).

The values after `OP_STR_N` depend on `#ifdef`s inside the enum (`USE_BACKREF_WITH_LEVEL`, `USE_CALL`, `USE_OP_PUSH_OR_JUMP_EXACT`), so only 0 and 1 are fixed. The translator maps upstream opcode names to the design's numbers at `W/classify/classify.py:200-250`.

---

## 1. VST route: `W/vm/vm_full.c` (+ `vm_full.h`)

### 1.1 Names against Oniguruma's opcodes

The code uses no opcode identifier:
- The switch labels are bare integers (`vm_full.c:51,73,85,88,93,109,114,126,153`, with `default` at `:167`). Opcode names appear only in trailing comments.
- `vm_full.h` defines names that `vm_full.c` never uses (0 occurrences of `VM_`): `VM_OP_STR`..`VM_OP_END` (`:23-32`), `VM_E_*` (`:19-21`), and `VM_MISMATCH`, `VM_STACK_LIMIT`, `VM_RETRY_LIMIT` (`:34-36`).
- Tags are the literals `0`/`1`/`2` (`:78,100,119,134,189,194`), and the return codes are the literals `-15`, `-17` and `-1` (`:75,95,116,178,185`).

| design opcode | comment in vm_full.c | header macro (unused) | Oniguruma |
|---:|---|---|---|
| 0 | STR (`:51`) | VM_OP_STR | OP_STR_1..OP_STR_5, OP_STR_N (six opcodes merged) |
| 1 | PUSH (`:73`) | VM_OP_PUSH | OP_PUSH; on the translated tier also OP_PUSH_OR_JUMP_EXACT1 and OP_PUSH_IF_PEEK_NEXT (`classify.py:203,233`) |
| 2 | JUMP (`:85`) | VM_OP_JUMP | OP_JUMP |
| 3 | FAIL (`:167`, default) | VM_OP_FAIL | OP_FAIL |
| 4 | MEM_START (`:88`) | VM_OP_MEM_START | OP_MEM_START |
| 5 | MEM_START_PUSH (`:93`) | VM_OP_MEM_START_PUSH | OP_MEM_START_PUSH |
| 6 | MEM_END (`:109`) | VM_OP_MEM_END | OP_MEM_END |
| 7 | EMPTY_START (`:114`) | VM_OP_EMPTY_START | OP_EMPTY_CHECK_START (name shortened) |
| 8 | EMPTY_END (`:126`) | VM_OP_EMPTY_END | OP_EMPTY_CHECK_END (name shortened) |
| 9 | END (`:153`) | VM_OP_END | OP_END |
| - | "OP_FINISH sentinel" (`:185`, sp == 0) | - | OP_FINISH (no opcode; implicit) |

Name matches:
- 7 exact: PUSH, JUMP, FAIL, MEM_START, MEM_START_PUSH, MEM_END, END.
- 1 family name: STR, for OP_STR_*.
- 2 shortened: EMPTY_START and EMPTY_END.

No number matches: design 0 is STR where upstream 0 is OP_FINISH, and design 1 is PUSH where upstream 1 is OP_END.

### 1.2 One case per opcode

One `switch (op)` (`:50-170`) has 9 case labels (0, 1, 2, 4, 5, 6, 7, 8, 9) plus `default` (`:167`), so 10 arms.
- Opcode 3 (FAIL) has no case of its own. It shares `default` with every value outside 0..9; such values are excluded by the precondition that `decode` accepts the code (DESIGN.md §2).
- `pc >= ncode` (`:171-173`) also fails as OP_FAIL, outside the switch.
- No opcode is split.

### 1.3 Generated temporaries

There are 0. The file is hand-written and no generator ran; the rule is that a local counts only if a tool introduced it.

All 17 locals are declared at the top (`:18-34`, from the VST/RefinedC subset rule): pc pos sp retries failed popping op a b i c1 c2 tag p0 found s0 e0.
- pc, pos, sp and retries are the names in DESIGN.md 6.1.
- a, b and tag are struct field names (DESIGN.md 2 and 6.1).
- The rest are the author's helpers.

### 1.4 Lines and functions

- 205 physical lines: 1 blank, 14 comment-only, 190 non-blank non-comment (NBNC).
- One function, `vm_match` (`:13-205`, 193 lines).
- `vm_full.h`: 43 physical lines, 25 NBNC, one prototype (`:38-41`) and no definition.

### 1.5 Crash mapping

`vm_match` runs from `:13` to `:205`, so n = 193 and the step is 38. The sampled lines are 51, 89, 127, 165 and 203.

| k | line | quoted | maps to | s |
|---:|---:|---|---|---:|
| 1 | 51 | `case 0:                       /* STR: bytes [a, a+b) of the pool */` | DESIGN.md 6.2, opcode 0 STR (IStr l); §2 table row 0 | 2 |
| 2 | 89 | `a = code[pc].a;` | case 4 (`:88`), MEM_START k: read of the group operand; DESIGN.md 6.2 row 4. The same text is at `:52,77,97,118,127`, so only the line number identifies the case | 4 |
| 3 | 127 | `a = code[pc].a;             /* with id a; at the same position, the */` | case 8, EMPTY_END id: read of the id; DESIGN.md 6.2 row 8 | 2 |
| 4 | 165 | `}` | end of END's normalisation loop (`:155-165`); DESIGN.md 6.2 row 9 | 4 |
| 5 | 203 | `}` | end of `if (failed != 0)` (`:174-203`); DESIGN.md 6.2 "Failing" paragraph | 4 |

Total: 16 s.

### 1.6 Annotations

Not applicable. There are no proof annotations and no ghost residue. The comment at `:7-9` saying the file stays in the VST/RefinedC subset is prose.

### 1.7 Shipped versus proved

- Shipped: `vm_full.c` and `vm_full.h`.
- The sha256 of `vm_full.c` is `6f1fe452…f6e4`, the requested value. It equals `FROZEN_C` in `routes/vst/full/build.sh:20`, which runs `sha256sum -c` before `clightgen -normalize vm_full.c` (`:31,36`).
- `vm_full.h` equals `FROZEN_H` (`:21`).
- The same digest is recorded at `effort.tsv:21` and `invocations.tsv:40-42`.

The file is byte-identical to what VST proves: VST proves the Clight that clightgen produces from this exact file, and CompCert's front end and the C preprocessor are trusted. The reviewer did not rerun the proof.

---

## 2. Pulse via KaRaMeL: `W/routes/pulse/gen/krml/Custard.c` (+ `.h`)

### 2.1 Names against Oniguruma's opcodes

There are no opcode identifiers and no comments.
- Dispatch is `switch (o.opcode)` (`:54`) with `case 0:`..`case 9:` (`:56,100,119,124,132,155,163,182,230`) and `default:` (`:254`).
- The source also uses literals (`0l ->`..`9l ->`, `VmPulse.fst:223-418`).
- All the source's per-case comments are dropped: `VmPulse.fst:224, 268, 286, 292, 302, 325, 335, 353-354, 408, 419`.
- Tags (`:110,144,173,206,300,306`) and return codes (`:104,136,168,270,291`) are literals.

The mapping to `OP_*` names is the one in §1.1, but it can only be recovered from the `.fst` or DESIGN.md §2, not from the C.

### 2.2 One case per opcode

One `switch` (`:54-258`) has 9 case labels plus `default` (`:254-257`), so 10 arms, with the same partition as `vm_full.c`.
- `pc >= ncode` is the `else` at `:260-261`.
- Nothing is merged or split.
- `normalize` (`VmPulse.fst:107-148`) is inlined into case 9 (`:232-248`).

### 2.3 Generated temporaries

Rule: a local is a temporary when no binder in `VmPulse.fst` corresponds to it (`let`, `let mut`, or a parameter). It is "renamed" when it is a source binder under another spelling.

There are 79 local declarations:
- **12 temporaries (5 distinct names):**
  - `_return` (`:27`) and `_return1` (`:28`);
  - `__anf0` ×5 (`:32,73,196,235,283`);
  - `_break` ×2 (`:65,188`);
  - `ite` ×3 (`:68,191,278`).
- **14 renamed source binders:**
  - `i1` ×3 for the shadowed `let mut i` (`:64` from fst `:234`, `:187` from `:359`, `:232` from `:119`);
  - `i11` (`:202`) for `let i1` (fst `:377`);
  - `pos_` (`:92`) for `pos'`;
  - `pc_` ×6 (`:93,113,128,149,159,176`) for `pc'`;
  - `sp_` ×3 (`:112,146,175`) for `sp'`.
- **53 verbatim source binders.**

### 2.4 Lines and functions

- 326 physical lines: 3 blank, 6 comment-only (the banner), 317 NBNC.
- One function, `vm_match` (`:10-325`, 316 lines).
- Header: 48 physical lines, 35 NBNC, no definition.
- Source functions with no C counterpart:
  - inlined: `normalize`, and `idx`, which became the `(size_t)(uint32_t)` cast on all 22 array accesses;
  - erased: the ghost functions `mk_ctx`, `advance`, `alloc_state`, `alloc_caps` and `restore`, and the propositions `pre_ok` and `post_ok`.

### 2.5 Crash mapping

`vm_match` runs from `:10` (the return type; the name is on `:11`) to `:325`, so n = 316 and the step is 63. The sampled lines are 73, 136, 199, 262 and 325. Taking `:11` as the signature line would put k = 5 at `:326`, past the closing brace.

| k | line | quoted | maps to (VmPulse.fst) | s |
|---:|---:|---|---|---:|
| 1 | 73 | `int32_t __anf0 = i1;` | `:235` `while (I32.lt !i b)`: the `!i` read in STR's loop guard. `i1` is the `let mut i` of `:234`; the `_break` test comes from the `break` at `:250` | 4 |
| 2 | 136 | `_return = -15;` | `:307` `return (-15l)` in `5l ->` (MEM_START_PUSH). The same text is at `:104` and `:168` (from `:273` and `:340`); only the enclosing `case 5:` tells them apart | 3 |
| 3 | 199 | `if (!ite)` | `:361` `while (I32.gt !i 0l)` (EMPTY_END scan), fused with the `break` flag from `:388` | 3 |
| 4 | 262 | `if (!_return1)` | No direct counterpart. This is KaRaMeL's return-elimination guard around the translation of `:429-499`; it exists because `:273/307/340/416` return from inside the `if` at `:212` | 4 |
| 5 | 325 | `}` | `:502`, the end of `vm_match` (the `unreachable ()` of `:501` is `:322-323`) | 3 |

Total: 17 s.

### 2.6 Annotations

Not applicable. All ghost code is erased: the GR references gj/gst/gm, the lemma calls, the asserts and the invariants. The only residue is the runtime string `"Pulse.Lib.Dv.unreachable"` (`:323`).

### 2.7 Shipped versus proved

Shipped: `gen/krml/Custard.c` and `Custard.h`. The provenance chain:
- `VmPulse.fst` `31fb904d…` was checked clean (`invocations.tsv:141`).
- KaRaMeL extraction ran on that same digest (`:142-143`).
- The C that `build.sh` step 5 compiled (`:145`) has the shipped `Custard.c`'s digest.

Gaps:
- `build.sh` does not contain the copy from `kc/` to `gen/krml/`.
- No digest of `Custard.h` is recorded.
- The C is not proved. It is trusted extraction output (`routes/pulse/TRUSTED`, last paragraph).

How the C differs from the `.fst`:
- **Renaming:** primes become `_`, the shadowed `i` becomes `i1`, and `i1` becomes `i11` (§2.3).
- **Return flag:** each `return` becomes `_return = v; _return1 = true;`, at 6 sites (`:104-105, 136-137, 168-169, 250-251, 270-271, 291-292`). There are 10 guard tests (`:44,107,139,170,262,273,279,294,316,322`). The `while (true)` of fst `:199` becomes `while (!_return1)` (`:44`).
- **Break and ANF:** `break` becomes a `_break` flag plus an `ite` guard (`:65-88`, `:188-216`), and the loop guards go through `__anf0`.
- **Inlined helpers:** `normalize` and `idx`.
- **Struct reads:** kept, e.g. `int32_t a = o.a;`. The nested `else { if }` at fst `:476-477` becomes `else if (tag == 1)` (`:306`).
- **Erased:** `let pc' = !pc` (fst `:403`, which only ghost code uses) and all ghost code.
- **Added:** `KRML_MAYBE_UNUSED_VAR(nstrs)` (`:26`). The `unreachable ()` becomes `KRML_EABORT(int32_t, "Pulse.Lib.Dv.unreachable")` (`:322-323`).
- **Globals:** there is no `custard_init_globals` and no global at all (a grep finds 0).
- **Header:** typedefs `vm_op` = `struct vm_op_s` and `vm_entry` = `struct vm_entry_s` (`Custard.h:13-28`), and `#include "krmllib.h"` (`:11`).
- **Retry ordering:** `retries := rt1` comes after the pop (fst `:491-495`, which documents it as a KaRaMeL workaround). It appears uncommented at `:316-317`.

---

## 3. Pulse via F*'s direct C back end: `W/routes/pulse/gen/direct/Custard.c` (+ `.h`)

### 3.1 Names against Oniguruma's opcodes

There are no opcode identifiers and no source comments.
- Dispatch is an `if`/`else if` chain on `o.opcode == 0..9` (`:35,70,84,87,92,110,115,129,167`), ending in `else` (`:187`).
- The only comment in the body is `/* Pulse.Lib.Dv.unreachable */` (`:245`).

The mapping is the one in §1.1, recoverable only from the `.fst` or DESIGN.md.

### 3.2 One case per opcode

There is no `switch`. The `if`/`else if` chain has 9 tests plus a final `else`, so 10 arms, with the same partition as the other two files.
- `pc >= ncode`: `:191-193`.
- `normalize` is inlined into the `== 9` arm (`:168-182`).

### 3.3 Generated temporaries

The rule is the same as in §2.3. There are 60 declarations:
- **11 temporaries (11 distinct names):** `_return` (`:6`), `_return1` (`:7`), `_ct2` (`:20`), `_break_1` (`:41`), `_ct5` (`:43`), `_break` (`:133`), `_ct4` (`:135`), `_return2` (`:194`), `_return3` (`:202`), `_ct6` (`:206`), `tmp` (`:244`).
- **22 renamed source binders:**
  - `i`: `i1_2` (`:40`, from fst `:234`), `i1_1` (`:132`, from `:359`), `i1` (`:168`, from `:119`);
  - `i1`: `i11` (`:144`, from `:377`);
  - `vi`: `vi_3`, `vi_2`, `vi_1`;
  - `pos'`: `pos_`;
  - `pc'`: `pc__5`, `pc__4`, `pc__3`, `pc__2`, `pc__1`, `pc_`;
  - `sp'`: `sp__2`, `sp__1`, `sp_`;
  - `e`: `e_2`, `e_1`, `e_3`;
  - `s0_1` and `e0_1` for `s0` and `e0`.
- **27 verbatim source binders.**
- **18 source binders inlined away:**
  - `a` ×8 (fst `:226,275,294,310,327,342,356,478`; read in the C as `o.a` or `e_3.a`);
  - `b` ×2 (`:227,383`);
  - `tag` ×2 (`:381,471`);
  - the pop's `s0` and `e0` (`:479-480`);
  - `vf` ×2 (`:254,429`);
  - `vfound` (`:392`) and `vp0` (`:393`).

### 3.4 Lines and functions

- 252 physical lines: 3 blank, 2 comment-only, 247 NBNC.
- One function, `vm_match` (`:4-250`, 247 lines). Its signature is a single 238-column line.
- Header: 36 physical lines, 27 NBNC.
- The source functions are absent from the C, as in §2.4.

### 3.5 Crash mapping

n = 247 and the step is 49. The sampled lines are 53, 102, 151, 200 and 249.

| k | line | quoted | maps to (VmPulse.fst) | s |
|---:|---:|---|---|---:|
| 1 | 53 | `uint8_t c2 = strs[(size_t)(uint32_t)(o.a + vi_3)];` | `:247` `let c2 = strs.(idx strs (I32.add a vi));`, with `a` (`:226`) inlined, `vi` renamed and `idx` inlined | 3 |
| 2 | 102 | `int32_t sp__1 = (vsp + 1);` | `:315` `let sp' = I32.add vsp 1l;` (MEM_START_PUSH). The same text at `:278` and `:345` became `sp__2` and `sp_` | 2 |
| 3 | 151 | `_break = true;` | `:388` `break` (EMPTY_END scan) | 3 |
| 4 | 200 | `_return1 = true;` | `:442` `return (-17l)`, with `:199` | 3 |
| 5 | 249 | `return _return;` | No single source line. This is the function's only exit and stands for all six source returns (`:273,307,340,416,442,465`); which one fired is in the value, not the line | 2 |

Total: 13 s.

### 3.6 Annotations

Not applicable. Ghost code is erased. The only residue is the comment at `:245`.

### 3.7 Shipped versus proved

Shipped: `gen/direct/Custard.c` and `Custard.h`.
- Extraction ran on the proved digest (`invocations.tsv:144`).
- The compiled `.c` has the shipped file's digest (`:146`).
- As for KaRaMeL, the copy from `dc/` to `gen/direct/` is not in `build.sh`, and no `.h` digest is recorded.
- The C is not proved; it is trusted extraction output.

How the C differs from the `.fst`:
- **Renaming:** suffixes are numbered against source order. `pc__5` is the first `pc'` (STR) and `pc_` the last (EMPTY_START). `e_2` is PUSH's `e`, `e_1` is MEM_START_PUSH's, `e` is EMPTY_START's and `e_3` is the pop's.
- **Return flag:** 6 sets (`:73,95,118,185,200,217`) and 12 tests (`:21,75,97,120,194-195,202-203,207,219,236,243`), plus the copies `_return2` and `_return3`. `while (true)` becomes an 8-line `_ct2` guard (`:19-27`).
- **Break:** `break` becomes `_break`/`_break_1` with `_ctN` guards (`:41-61`, `:133-154`, `:205-213`).
- **Dispatch:** `match` becomes an `if` chain.
- **Struct reads:** inlined (§3.3).
- **Inlined helpers:** `normalize` and `idx` (22 casts).
- **Erased:** fst `:403` and all ghost code.
- **Added:** `(void)nstrs;` (`:5`). `unreachable ()` becomes `int32_t tmp; abort(); _return = tmp;` (`:243-248`).
- **Globals:** there is no `custard_init_globals` and no global.
- **Header:** typedefs to `struct vm_op_s` and `struct vm_entry_s`, with the include guard `__CUSTARD_H` (`Custard.h:2-3`).

---

## 4. Further findings for a maintainer working from a crash or bug report

1. **The generated C has no route back to `VmPulse.fst`.**
   - *Where:* both `Custard.c` files.
   - *Problem:* there are no `#line` directives, no source comments and no opcode names. Every backtrace line has to be mapped by hand (§2.5, §3.5), and krml `:262` and direct `:249` map to no single source line.
   - *Unverified:* whether KaRaMeL `3384ecaf` or the direct back end can emit `#line` or comments. The local KaRaMeL at `e1c169a` lists no such option in `-help`, and F* was not available locally. Check with `krml -help` at `3384ecaf` and `fstar.exe --help` on the bench host.
   - *Change:* add the option in `build.sh` steps 3-4. If none exists, ship a generated C-line → fst-line map next to each `Custard.c`.

2. **Both back ends produce the same file name.**
   - *Problem:* both outputs are `Custard.c`/`.h`, told apart only by directory. `Custard.c:200` is `break;` in the EMPTY_END scan for KaRaMeL but `_return1 = true;` (the retry limit) for direct. A triager cannot tell which without asking.
   - *Change:* name the files per back end in the build/copy step, and put the back end in the banner.

3. **Opcode numbers collide with Oniguruma's.**
   - *Problem:* the design has STR = 0 and PUSH = 1, while upstream has OP_FINISH = 0 and OP_END = 1 (`regint.h:497-498`). Someone comparing a `vm_op` dump with an Oniguruma bytecode dump will read opcode 1 as OP_END. The names also differ: EMPTY_START/END for OP_EMPTY_CHECK_*, and STR for six opcodes. The mapping exists only in `classify.py:200-250` and DESIGN.md §2.
   - *Change:* add the upstream `OP_*` names to the rows of the DESIGN.md §2 table and to the comments at `vm_full.h:23-32`. The header change is Decision A.

4. **`vm_full.c` ignores its header's named constants.**
   - *Problem:* there are 0 uses of `VM_OP_*`, `VM_E_*` or `VM_*` return codes, so grepping `VM_STACK_LIMIT` finds no code. The three `-15` sites (`:75,95,116`) are linked to their meaning only by the header comment. The generated files have no names at all, because the `.fst` uses literals.
   - *Change:* use the macros in the case labels, tags and returns (Decision A).
   - *Unverified:* whether either back end keeps named constants rather than literals.

5. **Out-of-contract bytecode fails differently on each route.**
   - *Problem:* a group operand outside `1..nregs` (DESIGN.md 6.3, checked only by the trusted translator and driver) leads to a write at `regs[2*0-2]`.
   - *Test:* `MEM_START 0; END`, nregs = 1, regs = buf+2.
   - *Observed:* `vm_full.c` returns 0 (a "match") and silently overwrites `buf[0]` (111 → 0). Both generated files index `regs[(size_t)(uint32_t)(-2)]`, about 16 GiB past the base, and die with SIGSEGV (exit 139).
   - *Cost:* the same translator bug gives silent corruption in one build and a crash in the other two.
   - *Script:* `cc/group0.c`.
   - *Change:* whether the VM should check operands is Decision B.

6. **A debugger shows stale values in `vm_full.c`.**
   - *Problem:* the 17 locals are function-scoped (a subset rule) and reused. `b` is a length in STR (`:53`) but an EMPTY_START id in EMPTY_END (`:135`). `a` is an operand in the switch but a popped group in the pop loop (`:195`). `i`, `s0` and `e0` serve four loops. At a crash, `print b` shows whatever the last case left there.
   - *Change:* use a dedicated `id` variable at `:135` (Decision A).

7. **Return-flag control flow continues after a source `return` (both generated files).**
   - *Problem:* after `_return = -15; _return1 = true;` (krml `:104-105`), control passes the switch `break`, `:262`, `:44` and `:322` before `return _return;` (`:324`). Stepping in gdb runs code after the point where the source says the function returned. A breakpoint on "the -15 return" needs three sites with identical text. The direct back end adds `_return2`/`_return3` and the 8-line `_ct2` guard.
   - *Change:* this is back-end output (Decision C).

8. **Uninitialised read after `abort()` (direct).**
   - *Where:* direct `:244-247`, `int32_t tmp; abort(); _return = tmp;`.
   - *Problem:* this is unreachable, because the loop exits only with `_return1` set and `abort` is noreturn; gcc 15 `-Wall -Wextra`, gcc `-fanalyzer` and clang 21 `-Wall -Wextra` are all silent. But a reader, or an analyser that does not model noreturn, flags it as a use of an uninitialised variable. The two back ends also give different crash signatures for the same source line (fst `:501`): KaRaMeL `:322-323` prints "KaRaMeL abort at Custard.c:323" and calls `exit(255)` (KaRaMeL `include/krml/internal/target.h:202-204`), while direct raises SIGABRT.
   - *Change:* this is back-end output (Decision C).

9. **Reserved identifiers.**
   - *Where:* krml `__anf0` (`:32,73,196,235,283`) and direct `__CUSTARD_H` (`Custard.h:2-3`).
   - *Problem:* identifiers starting with `__` are reserved in every scope (C11 7.1.3). clang 21 `-Wreserved-identifier` and `-Wreserved-macro-identifier` warn on each, so a `-Werror` build with those warnings, or a conformance checker, rejects the shipped files.
   - *Change:* Decision C.

10. **Renames point at the wrong source variable.**
    - *Problem:* krml `i1` (`:64,187,232`) and direct `i1` (`:168`) are the shadowed `let mut i`, while fst `:377` binds its own `i1`, which is emitted as `i11`. Searching for `i1` in the `.fst` lands on the wrong binder. The direct back end's `pc__N` and `e_N` suffixes do not follow source order.
    - *Change:* give the three `let mut i` distinct names and drop the primes in `VmPulse.fst` (Decision D).

11. **The debugger cannot print source variables in the direct build.**
    - *Problem:* 18 binders are inlined away (§3.3), so `print a` fails and the maintainer has to evaluate `o.a` or `e_3.a`. KaRaMeL keeps these binders.
    - *Change:* Decision C.

12. **The generated C does not explain its deliberate divergence from `vm_full.c`.**
    - *Problem:* `retries` is stored after the pop: fst `:491-495` explains why, but krml `:316-317` and direct `:236-238` carry no comment, while `vm_full.c:176` increments first. Diffing the routes after a retry-limit report shows an unexplained reordering.
    - *Change:* covered by finding 1's line map.

13. **Toolchain provenance is missing from the generated files.**
    - *Problem:* krml `Custard.{c,h}:4` say "F* version: <unknown>". Direct `Custard.{c,h}:1` record no version, commit or input. `Custard.h:11` needs `krmllib.h`, which is not in the tree. `invocations.tsv` records the `.c` digests (`:145-146`) but not the `.h` digests. Someone reproducing a crash build cannot tell which F* produced the file.
    - *Change:* have `build.sh` record the F* commit (it already prints it in its "versions" step) and the header sha256 values in `invocations.tsv`, and have the copy step stamp the commit into the banner.

14. **Interface type names differ between routes.**
    - *Problem:* `vm_full.h` uses `struct vm_op` and `struct vm_entry`, while the generated headers use typedefs of `struct vm_op_s` and `struct vm_entry_s`. Including both headers gives a conflicting-types error, which is why `abi_check.c:7-9` renames `vm_match`. In gdb, `ptype` shows a different struct name on each route.
    - *Change:* map the names in the copy step or a wrapper header (Decision C).

15. **Some cross-references resolve on neither tree.**
    - *Problem:*
      - `vm_full.c:1-2` and `VmPulse.fst:2-4` cite `plans/10-generated-code.md`, which is absent on main.
      - `vm_full.c:6` and DESIGN.md `:159` cite `lab/09-representative-proof/rocq/Vm.v`.
      - `VmPulse.fst:12` opens `Vm`.
      - Both of the latter targets are absent on the #10 branch, which does not contain main. On the branch, the semantics each case "follows" cannot be opened.
    - *Change:* merge or rebase the branch onto main before shipping.

16. **DESIGN.md §1 names the wrong header for the full VM.**
    - *Problem:* `DESIGN.md:10` introduces `vm/vm.h`, whose `struct vm_entry` is the pilot's `{pc,pos}`. Section 6 (`:133-135`) corrects this 120 lines later.
    - *Change:* at `:10`, write "`vm/vm.h` (pilot) and `vm/vm_full.h` (full design, section 6)".

### Decisions

**A. Should the frozen `vm_full.c`/`.h` be edited?** This covers findings 3 (header part), 4 and 6.
- Option (a): keep the files frozen as the experiment's evidence and apply these items to the production VM.
- Option (b): edit now, re-freeze, and rerun `routes/vst/full/build.sh` and `vm/p4a.sh`.
- Recommendation: (a).
- If (b) is chosen: update `FROZEN_C`/`FROZEN_H` and `effort.tsv`.

**B. Should the shipped VM check operands outside the proved precondition (finding 5)?**
- Recommendation: yes, in the production design. A silent heap write is the failure mode the project exists to remove.
- This changes DESIGN.md 6.3 and the proofs, so it is not for experiment #10.

**C. Back-end output (findings 7, 8, 9, 11, 14).** These can only be fixed in KaRaMeL or F*.
- Options: report upstream, or accept and document.
- First check each item against the current back-end heads. The shipped output came from KaRaMeL `3384ecaf` with an unknown F* version.

**D. Should binders in `VmPulse.fst` be renamed (finding 10)?** This changes the proved source's digest and needs a clean re-check (74 s, `invocations.tsv:141`) plus re-extraction. The trade-off is the same as for A.

---

## 5. Side by side

| measure | vm_full.c (VST) | krml/Custard.c | direct/Custard.c |
|---|---:|---:|---:|
| physical lines (.c) | 205 | 326 | 252 |
| NBNC lines (.c) | 190 | 317 | 247 |
| NBNC lines (.h) | 25 | 35 | 27 |
| functions defined | 1 (vm_match) | 1 | 1 |
| vm_match lines | 193 | 316 | 247 |
| dispatch | switch | switch | if/else-if |
| arms (incl. default/else) | 10 | 10 | 10 |
| opcode identifiers in code | 0 (comments only) | 0 | 0 |
| local declarations | 17 | 79 | 60 |
| generated temporaries (decls / distinct) | 0 / 0 | 12 / 5 | 11 / 11 |
| renamed source binders | n/a | 14 | 22 |
| source binders inlined away | n/a | 0 (ghost-only pc' aside) | 18 |
| `_return1` tests / sets | n/a | 10 / 6 | 12 / 6 |
| crash mapping s (k=1..5) | 2,4,2,4,4 | 4,3,3,4,3 | 3,2,3,3,2 |
| crash mapping total s | 16 | 17 | 13 |
| sampled lines with no single source line | 0 | 1 (`:262`) | 1 (`:249`) |
| annotations / ghost residue | none | none | none |
| byte-identical to proved artefact | yes (sha256) | n/a: extraction of the proved .fst; .c digest = compiled | same |

About the mapping times:
- They measure an LLM reader: the interval between the start of the tool call that showed the C context and the end of the call that confirmed the source line.
- The reader had already read all three files and the `.fst` in full.
- They are lower bounds for a cold reading and cannot be compared with a human's times.

---

## 6. Method

All scripts are in `scratchpad/m4-t6/` and were run with `python3 -I`.

- **Digests:** `sha256sum` on each file, then `grep -n <sha256> effort.tsv invocations.tsv`.
- **Item 1:**
  - read each file;
  - `grep -c 'VM_' vm/vm_full.c` returns 0;
  - `opcode_values.py upstream/src/regint.h` gives the enum ordinals. It ignores `#ifdef`s, so only FINISH = 0 and END = 1 are quoted.
  - The translator mapping comes from `classify.py:200-250`.
- **Item 2:** case/default labels and `if` arms were counted by reading. Each arm is listed with its line in §§1.2, 2.2 and 3.2.
- **Item 3:**
  - `count_temps.py C_FILE [VmPulse.fst]` lists every local declaration in `vm_match`, using a regex on `int32_t|int|bool|uint8_t|vm_op|vm_entry` declarations. It classifies each one against the `.fst`'s binders (`let`, `let mut` and parameters). The output is in `temps_*.tsv`.
  - Hand corrections, needed because a back-end rename collides with the source binder `i1` at fst `:377`:
    - krml `i1` at `:64,187,232` and direct `i1` at `:168` are renamed `i`; the script prints them as source;
    - direct `i1_2` and `i1_1` are renamed from `i`, not from `i1`.
  - Corrected totals: krml 53 source / 14 renamed / 12 temporary; direct 27 / 22 / 11.
  - The inlined-away binders in the direct file were found by checking each `let` of fst `:170-502` against the C.
- **Item 4:** `count_lines.py FILE...` gives:
  - physical lines and blank lines;
  - comment-only lines, which are non-blank before removing `/* */` and `//` comments and blank after;
  - NBNC, which is the rest;
  - functions: a column-0 identifier followed by `(` whose `{` comes before any `;`.
- **Item 5:**
  - `sample_lines.py FILE SIG_LINE` with signature lines 13, 10 and 4. The closing brace is the first line equal to `}`; n = close − sig + 1, and the lines are sig + k·floor(n/5).
  - Each mapping was timed with `date +%s`: once at the start of the shell call that showed the C context, and once at the end of the next call, which confirmed the source line by grep.
- **Item 6:** `grep -n 'custard_init_globals\|#line\|rc::\|\[\['` on all six files returned no hits; the files were also read.
- **Item 7:** the digests above, plus reading the two `build.sh` scripts. No proof or extraction was rerun.
- **Compilation:**
  - gcc 15 `-std=gnu11 -O2 -Wall -Wextra` on the three `.c` files. The only warning is the unused `nstrs` at `vm_full.c:13`.
  - gcc `-fanalyzer` and clang 21 `-Wall -Wextra` on the direct file are silent.
  - clang 21 `-Wreserved-identifier` was run on all three files.
  - The KaRaMeL output was compiled against a local KaRaMeL at `e1c169a`, not the `3384ecaf` that generated it. `KRML_EABORT` is quoted from that local checkout.
- **Finding 5:** `cc/group0.c` was built three ways (`-DDESIGN` with `vm_full.c`, and once with each `Custard.c`) and run once each.
