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
