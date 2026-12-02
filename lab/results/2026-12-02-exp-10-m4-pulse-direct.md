# Experiment #10, milestone 4, run `m4`, entry 4: stack C, Pulse through F\*'s direct C back end

**What.** T1-T4 for the Pulse VM extracted through F\*'s direct C back
end (`--codegen C`): `routes/pulse/gen/direct/Custard.c`, compiled by
GCC at `-O3 -DNDEBUG` (column `pulse-direct`). Same proof, same source
as entry 3, including the store of `retries` after the pop loop that
the KaRaMeL bug (FStarLang/karamel#812) required. The direct back end
extracted the source before that workaround without error (run `m3`,
entry 2), but both back ends start from one source.
Provenance, harness and protocol: entry 1.

## T1: build

- The committed C is byte-identical to a fresh extraction (entry 1).
- `abi_check.c` compiles with `-Werror` against `gen/direct/Custard.h`:
  FStar#4932 is not triggered.
- GCC `-Wall -Wextra`: no warning.

## T2: agreement

As entries 2 and 3: 0 differences with `onig-threaded` on every call of
both tiers and every probe, every output byte-identical to
`vm_full.c`'s, and the same large-subject match counts and catastrophic
outcomes as every other column.

## T3: dispatch

- The direct back end prints the `match` on the opcode as an
  `if`/`else if` chain on `o.opcode == 0` to `== 9`, ending in `else`.
- **GCC turns the chain into a jump table.** The disassembly of
  `vm_match` has the same 10-entry table and `notrack jmp *%r12` as
  `pulse-krml`; the two `vm_match` bodies differ only in the order of
  two adjacent compare instructions (`disasm/`, `diff` of the two
  `.vm_match.s` files), and both objects have 1,057 bytes of text. So at
  `-O3` the C-level `switch` versus `if`-chain difference does not reach
  the machine code here.
- **Threaded dispatch inside the proof: not expressible.** Pulse has no
  labels or `goto`. F\*'s C printer emits only plain `goto label;`
  (`src/custard/FStarC.Custard.PrintC.fst:3804`, `:5120`, read on a
  local F\* checkout at `27af782b68`, not on the release `b92b0f87`), no
  label values.

## T4: timing

`pulse-direct` and `pulse-krml` are indistinguishable: per cell, the
time ratio is 0.999-1.002 on short subjects, 0.996-1.003 on large
subjects and 0.994-1.008 on the analogues, inside each column's
run-to-run spread. The figures and ratios of entry 3 therefore hold for
this column to within 0.8%; the column's own rows are in `ratios.md`.
For instance, strict VS Code short subjects: 281.3 ns per call, ×1.62
(1.60-1.62) against `noopt-switch`; strict log large subjects: 121.97
MB/s, ×1.68 (0.62-1.88); `(a|aa)+(b|c)`: ×0.85 (0.83-0.92) against
`noopt-switch`.
