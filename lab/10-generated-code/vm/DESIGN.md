# Experiment #10, P0: the fixed VM design

The design every route of experiment #10 proves (plan
`plans/10-generated-code.md`, P0). It is written before any proof and is
the same for every route. The pilot slice (P2) is the part listed in
section 4.

## 1. Interface

`vm/vm.h`:

```c
int vm_match(struct vm_op *code, int ncode, unsigned char *strs, int nstrs,
             unsigned char *subject, int len, int start,
             int *regs, int nregs,
             struct vm_entry *stack, int stack_cap, int retry_limit);
```

One `match_at` call at start position `start`
(`upstream/src/regexec.c:3068`). It returns:

- the match length `r >= 0`, as `onig_match_with_param` does
  (`regexec.c:5413`); experiment #9's `Match e` is `e - start`;
- `-1`, `ONIG_MISMATCH`;
- `-17`, `ONIGERR_RETRY_LIMIT_IN_MATCH_OVER`;
- `-15`, `ONIGERR_MATCH_STACK_LIMIT_OVER`.

Preconditions: `0 <= start <= len <= INT_MAX`; `subject` holds `len`
bytes; `code` holds `ncode` operations that `decode` (section 2) accepts
against the `nstrs` bytes of `strs`; `stack` holds `stack_cap` entries;
`1 <= retry_limit <= INT_MAX`; `regs` holds `2 * nregs` ints.

## 2. Bytecode format and `decode`

An operation is `struct vm_op { int opcode; int a; int b; }`, indexed like
`reg->ops`. Jump and push targets are absolute operation indices, as in
experiment #9 and as `classify/classify.py` writes them. String operands
live in the byte pool `strs`, addressed by `(offset, length)`.

| opcode | instruction (#9) | a | b |
|---:|---|---|---|
| 0 | `IStr` | pool offset | length |
| 1 | `IPush` | target | - |
| 2 | `IJump` | target | - |
| 3 | `IFail` | - | - |
| 4 | `IMemStart` | group | - |
| 5 | `IMemStartPush` | group | - |
| 6 | `IMemEnd` | group | - |
| 7 | `IEmptyStart` | id | - |
| 8 | `IEmptyEnd` | id | - |
| 9 | `IEnd` | - | - |

`decode` is the pure function from such an array and pool to
experiment #9's `list instr`. It fails on an unknown opcode, a negative
or over-`INT_MAX` operand, or a string outside the pool. It is written
in Rocq (`vm/rocq/Spec.v`) and in F\* (`vm/fstar/Spec.fst`), as
transcriptions of each other.

## 3. Correctness statement

Written in `vm/rocq/Spec.v` (`vm_post`) and `vm/fstar/Spec.fst`
(`vm_post`). Take code `c` that `decode` accepts (`cs = decode c`), a
subject `s`, `start <= len`, a retry limit `L >= 1` and a stack capacity
`K`. If `vm_match` returns `r`, then:

1. If `r` is neither -17 nor -15, there is a fuel `f` such that
   `vm f cs nregs s start` returns:
   - `Match (start + r) regs'` when `r >= 0`, where `regs'` is the region
     `vm_match` reports. A group is reported only when its end is set
     (`regexec.c:3347-3357`).
   - `NoMatch` when `r = -1`.
2. `r = -17` only if `retries f cs s (init start) >= L` for some fuel
   `f`. `retries` counts the failures of experiment #9's `run`: every
   step that goes through `Vm.fail`, including the final pop that
   reaches `EFinish`. Upstream runs `CHECK_RETRY_LIMIT_IN_MATCH` after
   that pop too (`regexec.c:4674-4677`), and its test is `>=` (`:1559`).
3. `r = -15` only if `maxdepth f cs s (init start) > K` for some fuel
   `f`. `maxdepth` is the largest number of entries above the `EFinish`
   sentinel in a state of the run.
4. `r` is -1, -15, -17 or non-negative.

`retries`, `maxdepth` and `decode` are defined beside experiment #9's
`run` in `vm/rocq/Spec.v` and `vm/fstar/Spec.fst`; experiment #9's files
are not edited. The fuel exists because experiment #9 proved `run_mono`,
`run_det` and `vm_det`. For code produced by experiment #9's `compile`,
its main theorem carries item 1 to the semantics. For Oniguruma-compiled
code, the proved property is items 1-4 against experiment #9's VM.

The statement is partial correctness: it says what a returned value
means, not that `vm_match` returns.

## 4. The pilot slice

`vm/vm.c` is the slice. Its operations are `STR` (0), `PUSH` (1), `JUMP`
(2), `FAIL` (3) and `END` (9), and anything else fails as `FAIL` does.
The backtrack stack holds `struct vm_entry { int pc; int pos; }`
alternatives only. The pilot's statement is `vm_post_slice`: section 3
under the hypothesis that every instruction of `decode c` is `IStr`,
`IPush`, `IJump`, `IFail` or `IEnd`. `regs` is then unchanged, and the
reported region is all unset (`region nregs []`).

`vm.c` is written in the intersection of the subsets VST and RefinedC
accept: one call or memory access per expression, no `&&` or `||`, no
`goto`, and declarations at the top. P1 checked that `clightgen`
(CompCert 3.18) and RefinedC's front end accept it as written. Before
the pilots, the driver `driver/vmcheck.c` checked it against
`onig-threaded`'s per-position `onig_match_with_param` on the strict
tier's slice cases (80,293 calls, no difference). It is then frozen,
with its sha256 recorded in `effort.tsv`. A pilot that must change it
records the change, and the other pilot re-checks on the changed file.

The full design (P4) adds the capture and empty-check operations, a
tagged stack entry, and the `regs` writes.

## 5. Left to trusted code

- the translator from Oniguruma's dump to this format
  (`classify/classify.py`);
- `decode`, as a definition;
- the work-file reader;
- the outer loop over start positions, which advances by one character
  and uses experiment #12's find-all rule (`driver/vmcheck.c`, later the
  timing adapter);
- the adapter's capture-array conventions (unset is -1, group 0 is
  `[start, start + r)`).

## 6. The full design (P4)

`vm/vm_full.c` and `vm/vm_full.h` are the design the finishing routes
prove: VST for stack A (decision J with decision N), Pulse for stack C.
They keep section 1's interface and return codes and section 2's
bytecode and `decode`, and run all ten operations. `vm/vm.c` and
`vm/vm.h` stay the frozen pilot slice. `vm_full.h` replaces `vm.h` for
the full design (same `struct vm_op`, a wider `struct vm_entry`); the two
headers are not included together.

### 6.1 State

- `pc`, `pos`, `retries`, as in the slice.
- The captures live in the caller's `regs` while the VM runs: for group
  `k` in `1..nregs`, `regs[2k-2]` is its start and `regs[2k-1]` its end,
  `-1` for unset. They represent #9's `mcaps` through `mget`: for every
  such `k`, `mget k m = (start, end)` with `-1` read as `None`. The VM
  first sets every entry to `-1` (#9's empty `mcaps`).
- The backtrack stack holds `sp` entries above the `EFinish` sentinel,
  which is implicit (`sp = 0`). An entry is
  `struct vm_entry { int tag; int a; int b; int c; }`:

  | tag | entry (#9's `Vm.entry`) | a | b | c |
  |---:|---|---|---|---|
  | 0 | `EAlt pc pos` | pc | pos | 0 |
  | 1 | `EMemStart k (s, e)` | k | saved start, `-1` for `None` | saved end, `-1` for `None` |
  | 2 | `EEmptyStart id pos` | id | pos | 0 |

  Every push writes all four fields.

### 6.2 Operations

Each case follows #9's `Vm.step` (`lab/09-representative-proof/rocq/Vm.v`):

| opcode | #9 | C |
|---:|---|---|
| 0 `STR` | `IStr l` | as in the slice |
| 1 `PUSH a` | `IPush a` | push `(0, a, pos, 0)`; `-15` when `sp = stack_cap` |
| 2 `JUMP a` | `IJump a` | `pc := a` |
| 3 `FAIL` | `IFail` | fail |
| 4 `MEM_START k` | `IMemStart k` | `regs[2k-2] := pos`, end kept |
| 5 `MEM_START_PUSH k` | `IMemStartPush k` | push `(1, k, regs[2k-2], regs[2k-1])`, then start `:= pos`, end `:= -1`; `-15` when full |
| 6 `MEM_END k` | `IMemEnd k` | `regs[2k-1] := pos`, start kept |
| 7 `EMPTY_START id` | `IEmptyStart id` | push `(2, id, pos, 0)`; `-15` when full |
| 8 `EMPTY_END id` | `IEmptyEnd id` | scan the stack from the top for the first tag-2 entry with this id (#9's `empty_start`); found at `pos`: `pc := pc + 2` (skip the loop's jump), otherwise `pc := pc + 1` |
| 9 `END` | `IEnd` | unset both halves of every group whose start or end is `-1` (#9's `region`: a group is reported only when both are set), then return `pos - start` |

Failing (`FAIL`, a mismatching `STR`, `pc` outside the code): count the
retry and return `-17` when `retries >= retry_limit`, as in the slice;
then pop entries until a tag-0 one, which gives `pc` and `pos`. A tag-1
entry restores its group's start and end into `regs`; a tag-2 entry is
dropped. Reaching `sp = 0` returns `-1`. This is #9's `Vm.pop` and
`Vm.fail`.

### 6.3 Preconditions added to section 1's

`decode` accepts any group operand in `0..INT_MAX`; the C VM also needs:

- every group operand of `MEM_START`, `MEM_START_PUSH` and `MEM_END` is
  in `1..nregs` (Oniguruma numbers groups from 1; the translator's
  `ngroups` is `nregs`);
- `ncode < INT_MAX`, so that `pc + 2` does not overflow;
- `0 <= nregs` and `2 * nregs <= INT_MAX`; `regs` holds `2 * nregs` ints.

The driver (`driver/vmcheck_full.c`) checks the first two per pattern;
no pattern of either tier or of the probes breaks them.

### 6.4 Statement

`vm_post` (section 3), with `regs'` the spans read back from `regs` for
groups `1..nregs` (unset when `-1`), for all ten operations. No
hypothesis restricts the instructions, unlike `vm_post_slice`. On `-1`,
`-15` and `-17`, `regs` holds unspecified values (the caller gets the
array back).

### 6.5 Check against Oniguruma

`vm/p4a.sh` (bench host): `check` runs `vm_full.c` through
`driver/vmcheck_full.c` on every case of both tiers of the four
workloads, against milestone 1's `onig-threaded` per-position
`onig_match_with_param` column, comparing result, match span and every
capture. The workloads contain no `EMPTY_START`, `EMPTY_END` or `FAIL`
and no limit case, so `probes` adds `vm/p4a_probes.py`'s triples (empty
loops, captures restored by backtracking, the catastrophic analogues at
the retry limit, UTF-8 subjects), compiled and classified like any
pattern, compared the same way, and run again with stack capacities 1,
2, 4 and 8, where every result must be the unlimited one or `-15`.
`clightgen` runs on the `vst` switch, and the generated Clight compiles.
Results: `lab/results/2026-12-01-exp-10-m3-full-design.md`.

### 6.6 #9 against Oniguruma on captures and empty checks

The design follows #9. Where #9 and upstream's `match_at` differ, the
difference cannot be reached by bytecode that `onig_new` emits in the
tiers:

- `EMPTY_END` with no open `EMPTY_START` of its id: #9 continues with
  `pc + 1`; upstream's `STACK_EMPTY_CHECK` (`regexec.c:2437-2441`)
  assumes one exists. The compiler always emits the pair.
- A group with an end but no start at `END`: #9 reports it unset;
  upstream reports it set when its end is valid and reads its start
  regardless (`regexec.c:3349-3356`). `MEM_END k` always follows
  `MEM_START k` or `MEM_START_PUSH k` on the same path.
- `EMPTY_END`'s skip: upstream's Release build skips the next operation
  unconditionally, as #9 does; the check that it is a jump or push is
  only compiled with `ONIG_DEBUG` and switch dispatch
  (`regexec.c:4239-4253`).
