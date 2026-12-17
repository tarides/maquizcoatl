# Experiment #10 follow-up (issue #46), entry 2: front end (question 1)

**What.** Plan step 2: four spellings of the handlers' tail call, each
passed through `clightgen -normalize` and `ccomp -c`
(`lab/10-tail-call-dispatch/frontend.sh`). S0-S2 are made from the frozen
`probe.c` by replacing `TAIL_RETURN`; S3 is `probe.c` itself. Also
checked: whether CompCert defines `__COMPCERT__`, on which `tail.h`
relies.

**Why.** Question 1 of issue #46: which spelling of a guaranteed tail
call can live in a file that `clightgen` accepts.

## Result

| Variant | Spelling | `clightgen` | `ccomp -c` |
|---|---|---|---|
| S0 | `return f(c, pc, acc, fuel);` | accepted | accepted |
| S1 | `__attribute__((musttail)) return f(…);` | `syntax error after ')' and before 'return'` | same |
| S2 | `[[clang::musttail]] return f(…);` | `syntax error after ';' and before '['` | same |
| S3 | `TAIL_RETURN f(…);` from `tail.h` | accepted | accepted |
| — | `int compcert_defined = __COMPCERT__;` | accepted | accepted |

All as the plan predicted from `cparser/pre_parser.mly:843`. The
results are the same on the first freeze of `probe.c` and on the
second.

**Answer to question 1.** The `TAIL_RETURN` macro of `tail.h`:

- under CompCert, a plain `return`;
- where `__has_attribute(musttail)` holds, `__attribute__((musttail)) return`;
- otherwise, a plain `return`, with `TAIL_GUARANTEED` set to 0.

The file `clightgen` translates, and VST proves, is the file shipped.
GCC 15 and Clang see one attribute the proof does not. That attribute
is the probe's only trusted line: one `#define` in `tail.h`.

`clightgen` preprocesses with the host's `gcc -E`, where GCC 15 makes
`__has_attribute(musttail)` hold. That is why `tail.h` tests
`__COMPCERT__` first.

Raw output: `2026-12-17-exp-10-tail-s1-raw/frontend/frontend.txt`, and
the Clight translation of S3 in `frontend/probe.v`.
