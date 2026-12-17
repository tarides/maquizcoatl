# Experiment #10 follow-up (issue #46), entry 11: fallbacks for compilers without a tail-call guarantee

**What.** The plan's "Fallback" section: the cost of each way of building a tail-call VM where no compiler guarantee exists, from entries 3 and 7 (the measured behaviour) and entry 9 (proof cost).

**Why.** The recommendation on issue #44 has to say what adopting tail calls would require of the build. The experiment does not choose a fallback.

## Where a guarantee exists, and where it does not

Measured on the probe (entry 3) and on the slice (entry 7):

| Compiler | Jumps, stays within 256 KiB of stack | Overflows |
|---|---|---|
| GCC 15.2, Clang 23.1.5 (`musttail`) | every level, `-O0` included | — |
| CompCert 3.18 (proved tail-call pass, no user-facing guarantee) | `-O` (= `-O1`…`-O3`) | `-O0`, `-fno-tailcalls` |
| GCC 13.3 (sibling calls only) | `-O2`, `-O3` | `-O0`, `-O1` |
| emcc 7.0.0 | with `-mtail-call` (`musttail` then holds) | without it, at `-O0` and `-O2` |

**Who is outside the guarantee:**

- GCC before 15, which includes Ubuntu 24.04's default compiler (13.3);
- any debug build (`-O0`, `-O1`) with such a GCC, and CompCert at `-O0`;
- emscripten builds without `-mtail-call`.

## The options

| Option | Safety | Cost |
|---|---|---|
| **Refuse to build** without `musttail` (`TAIL_GUARANTEED` = 0 is an error) | safe | Excludes GCC before 15 at every level, and emscripten without `-mtail-call`. CompCert would need an exception for `-O`, which is safe by its proved pass but not by a statement to the user, and a refusal at `-O0`. |
| **Rely on optimisation** (`-O2` or more for GCC 13, `-O` for CompCert) | unsafe in debug builds | A `-O0` or `-O1` build overflows the stack on a long match (entries 3, 7). That is a crash, against issue #45's promise of a defined error. The proof cannot catch it (VST's guarantee does not cover stack depth). |
| **Trampoline:** handlers return the next handler, and a loop calls it | safe everywhere | The loop's call site is again one indirect branch shared by all opcodes, which is what tail calls were meant to remove. The handlers need a second form of specification (the loop's invariant again, plus a "next handler" result). Not measured. |
| **Ship the `switch` VM as well,** chosen at build time | safe everywhere | Two VMs to prove and maintain. On the slice, the tail-call proof alone is 696 lines against the `switch` proof's 386, and checks in 273 s against 79 s (entry 9). Agreement between the two would need its own checking. |

**Against all four**, entry 8 found the tail-call VM about 1.5 times slower than the `switch` VM on the one pattern timed. On the slice, GCC compiles the `switch` as a branch tree, not as one shared indirect jump (entry 10). A fallback buys safety for a shape that has not yet shown a speed benefit.
