# Upstream reports

This file records the bugs the experiments found in third-party tools, and what was reported to those tools' projects. Only the maintainer files anything on an external project (CLAUDE.md). The pipeline finds and reproduces bugs, drafts reports, and tracks each report in an issue here.

Oniguruma itself is not listed. `kkos/oniguruma` is archived, so a bug found in the C library becomes a deviation in `spec/deviations.md`, not an upstream report.

## Filed

| Tool | Upstream item | Filed | Status (2026-12-02) | Found by | Tracked in |
|------|---------------|-------|---------------------|----------|------------|
| F\* (Custard back end) | Issue [FStarLang/FStar#4932](https://github.com/FStarLang/FStar/issues/4932): "Custard: an entry point whose body is a tail call on its last parameter is emitted with one parameter fewer" | 2026-11-24 | closed as completed on 2026-11-30, by #4933 | experiment #5, milestone 1 | issue #29 (closed); [`lab/results/2026-11-24-exp-05-eta-upstream.md`](../lab/results/2026-11-24-exp-05-eta-upstream.md) |
| F\* (Custard back end) | Pull request [FStarLang/FStar#4933](https://github.com/FStarLang/FStar/pull/4933): "Custard: a root keeps its binders on fixed-arity backends (#4932)", a proposed fix | 2026-11-24 | merged on 2026-11-30 (`bc82646198`) | follow-up of #4932 | not recorded elsewhere in this repository |
| Why3 (`why3 execute`) | Post on the why3-club mailing list: type mismatch on a polymorphic constructor value holding a list. No link to the post is recorded. | 2026-11-25 | no answer recorded | experiment #6, milestone 1; confirmed on Why3 master by milestone 2 | issue #36 (closed); [`lab/06-spec-speed/why3/bug/`](../lab/06-spec-speed/why3/bug/) |
| Why3 (`-a compute`) | Post on the why3-club mailing list, with a tested patch: `-a compute` dies with `anomaly: File "src/core/trans.ml", line 503, characters 29-35: Assertion failed`. No link to the post is recorded. | 2026-11-27 | no answer recorded | experiment #7, entry 5 | [`lab/results/2026-11-19-exp-07-sanity-lemma.md`](../lab/results/2026-11-19-exp-07-sanity-lemma.md) |
| KaRaMeL (`krml`) | Issue [FStarLang/karamel#812](https://github.com/FStarLang/karamel/issues/812): "`ETernary in stmt position` on a Pulse loop with `return` followed only by ghost code" | 2026-12-02 | open | experiment #10, milestone 3 (Pulse route) | issue #8; `lab/results/2026-12-01-exp-10-m3-pulse.md` and `lab/10-generated-code/routes/pulse/probe/Tern.fst` on branch `exp/10-generated-code` (PR #27) |

### F\* eta-reduction (FStarLang/FStar#4932)

**The bug.** F\*'s direct C back end (Custard) eta-reduces an extraction root whose body is a tail call on its last parameter. In the generated C, `eta_d` takes one parameter instead of two and returns the function `g` rather than calling it. A caller that declares the F\* signature compiles silently and gets garbage. A caller that includes the generated header is rejected by the C compiler.

**What was checked.**
- The bug reproduces without Pulse, in plain F\*: see the follow-up comment on the issue.
- It is unchanged on F\* master `6e901139c6`.

**What experiment #5 did.** It works around the bug in its Pulse prototype.

### KaRaMeL ternary in statement position (FStarLang/karamel#812)

**The bug.** krml stops with `ETernary in stmt position?: (@1 ? () : ())` on a Pulse function where a `while` loop containing a `return` sits in an `if` branch and only ghost code follows it in that branch. After erasure, the guard `if (!_return1) { () }` is a unit `if` with pure branches; `Simplify.use_ternary_op` turns it into an `ETernary`, which `AstToCStar` rejects in statement position (read from the code, not traced). F\*'s direct C back end extracts the same module.

**What was checked.**
- It reproduces on the krml bundled with F\* v2026.11.15 (`3384ecaf`) and on KaRaMeL master `6bd5918c` with F\* master `6e901139c6`.
- Deleting the ghost call, or replacing it with real code, makes krml succeed.

**What experiment #10 did.** Its Pulse VM moves the store of `retries` from before the pop loop to after it, so extracted code follows the loop (deviation 1 of the Pulse entry).

### Why3 `execute` type mismatch (why3-club)

**The bug.** `why3 execute` fails with "Type mismatch between ... and int" on a polymorphic constructor value that holds a list. The module type-checks, and `why3 extract` produces correct OCaml for it.

**What was checked.** It reproduces on Why3 1.9.0 and on master `5c30f60`. The reproducer is `lab/06-spec-speed/why3/bug/bug.mlw`.

**What experiment #6 did.** It works around the bug in its Why3 semantics. Experiment #7 hit what is probably the same bug on a list constant built from list constants (`lab/results/2026-11-19-exp-07-review-fixes.md`, follow-ups).

### Why3 `-a compute` anomaly (why3-club)

**The bug.** `why3 prove -P <prover> -a compute` dies with an assertion failure in `src/core/trans.ml:503` on any goal. Since 1.9.0, `compute` takes optional flags, so it is registered as a transformation with arguments, and `why3 prove` applies transformations given to `-a` without arguments through a function that asserts on such transformations. Every transformation with arguments fails the same way when `-a` gives none. CHANGES.md names `compute` as the replacement for the deprecated `compute_in_goal`, so the documented form is the one that crashes.

**What was checked.** It reproduces on Why3 1.9.0 and on master `5c30f6091`, with a three-line module. A patch to `src/tools/why3prove.ml` fixes it and adds a `bench/valid/compute` test; Why3's goodfiles, badfiles and drivers bench categories pass with it.

**What experiment #7 did.** It used `compute_in_goal`, which gives up cleanly.

## Found, already reported by others

This bug, found by the experiments, had already been reported upstream by someone else. It is closed for this project.

| Tool | Problem | Upstream | Status | Where recorded |
|------|---------|----------|--------|----------------|
| Verus 0.2026.11.02 | Given a Z3 version it does not support, without the opt-out flag, Verus panics (`air/src/smt_verify.rs:204`), then panics again while unwinding and aborts with a core dump, instead of printing a clean error. | Issue [verus-lang/verus#1044](https://github.com/verus-lang/verus/issues/1044) (2024), reopened for this case | Fixed by [verus-lang/verus#3328](https://github.com/verus-lang/verus/pull/3328), merged on 2026-11-24, released in 0.2026.11.29.f823b28. The version check still prints panic messages, then exits with an ordinary error; the maintainer does not pursue that. | [`lab/results/2026-11-25-exp-09-verus-m3.md`](../lab/results/2026-11-25-exp-09-verus-m3.md); seen again in issue #34's run 4 |
