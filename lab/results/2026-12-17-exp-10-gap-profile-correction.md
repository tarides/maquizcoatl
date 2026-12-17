# Experiment #10 follow-up (issue #50): correction to the reading

**What.** A correction to the "Reading" of `2026-12-17-exp-10-gap-profile.md`, found while reviewing issue #52. That entry is not edited; where the two differ, this entry holds. The measurements stand. Only their reading changes.

**Why.** Issue #52 tracks the backtracking gap, and its candidates came from that reading.

## The comparison the reading missed

On `(?:a|aa)+(?:b|c)`, with jq's syntax, at n = 4096, on the same bench host, with the same bytecode (milestone 2's `cata.code`, pid 1) and the same reference (`noopt-threaded`: 0.0693 s in issue #48's series, 0.0694 s in issue #46's):

| VM | `switch` | tail calls | Source |
|---|---:|---:|---|
| the five-operation slice, `vm.c` | 0.0617 s | 0.0969 s | `2026-12-17-exp-10-tail-s2-raw/timing/summary.md` |
| the full VM, `vm_full.c` | 0.1055 s | 0.0981 s | `2026-12-17-exp-10-tailfull-raw/t48/summary.md` |

- **What this rules out.** The slice VM has the same generic `STR` loop over a string pool and the same `pc < ncode` check on every dispatch as the full VM. It is nevertheless 1.7 times as fast on identical bytecode, and faster than Oniguruma (×1.12). So the string loop and the `pc` check are not the main cause on this pattern, though they were the first two candidates of the reading.
- **Stack entry size.** Oniguruma's stack entry, `StackType`, is 32 bytes on x86-64: `type`, `zid` and a union of up to three pointers (`upstream/src/regexec.c:1289-1333`). That is twice the full VM's 16, and Oniguruma is faster. Entry size is not the cause.
- **What differs** between the slice and the full VM on this bytecode, none of it measured individually:
  1. the `switch` shape: GCC compiles the slice's five cases as a branch tree, and the full VM's ten as one jump table;
  2. the push: four fields of a tagged entry, against two;
  3. the failure path: a loop over tagged entries with `failed` and `popping` flags, against one pop.
- **"Dispatch is the smaller part"** holds for what issue #50 measured, the number of dispatches (identical) and mispredictions (negligible). It does not hold for the cost of the jump-table dispatch itself, which is unmeasured, and which candidate 1 concerns.
- **The `pc` check and issue #43.** The reading said the `pc` check could go "once the bytecode is validated (issue #43)". Issue #43's precondition covers opcodes, string operands and group operands, not jump targets staying inside the code. In the specification, falling off the code is a failure, so dropping the check needs a new precondition and its proof.

Issue #52 was revised to match (2026-12-17), and corrections were posted on issues #50 and #44. The decision on issue #44 is unchanged: options 2-4 not pursued for the first release, `switch` kept.
