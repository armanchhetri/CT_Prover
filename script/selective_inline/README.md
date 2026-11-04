# Selective inlining in the CT-Prover pipeline

SMACK marks every procedure `{:inline 1}`, and bam copies the mark into both
product programs, so Boogie verifies steps 2 and 3 on one fully inlined
program. This step runs right before the first Boogie call of each stage
(`findbuginboogie.py`, `rounds_of`) and keeps inlined only the procedures the
constant-time obligations depend on. Every other procedure becomes a contract
that Boogie verifies once.

```
smack -> decrypt.bpl
bam-7 -> decrypt-bool-0.bpl   --apply.py-->  decrypt-bool-0.bpl (rewritten)    -> Boogie round loop (rounds.py)
bam-5 -> decrypt-tmp.bpl
           errorline -> process_mark -> decrypt-shadow-0.bpl --apply.py--> (rewritten) -> Boogie round loop (rounds.py)
```

It is switched on by a flag:

```bash
python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py --selinline            # with selective inlining
python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py                        # stock pipeline
CT_SI_OPTS="--context-budget 100" python3 .../vfct_find_bug.py --selinline    # with options for apply.py
```

Without `--selinline` the commands and files are the stock ones. A config
file can still be given as the first argument that is not a flag.
`CT_SI_OPTS` passes extra options to `apply.py`, for example
`--context-budget 100` or `--no-local-demand`.

## Files

| file | role |
|---|---|
| `apply.py` | decides inline or contract per procedure and rewrites the product in place; keeps the input as `<e>-<stage>-0-full.bpl`, writes the decision to `<e>-<stage>-si.json` and a summary to `<e>-<stage>-si.log` |
| `rounds.py` | replaces `SecondAnalysis.py` in the round loop: comments out failed bam invariants as before, and removes the added clauses Boogie did not verify |
| `demand.py` | the dependence analysis (from `slicing/selective-inline`, with `TwinBases` for the shadow product) |
| `contracts.py`, `footprints.py` | frame clauses and the buffer lengths they need |
| `bpl.py`, `slicer.py` | Boogie parser and backward slicer, copied unchanged from `slicing/ddquery` |

## What a contract is

A procedure is kept inlined if a call to it may write a memory cell an
obligation reads, or if its result is needed. Two exceptions: the entry is
always kept, and `$`-procedures (SMACK's memory model) are always inlined.
Every other procedure loses `{:inline 1}` and gets:

- `modifies`: the globals it and its callees assign;
- `requires {:si} ...`: the parameters its obligations need public
  (`$pK.dup == 0` in step 2, `$pK == $pK.shadow` in step 3), and the memory
  cells they read at a fixed offset from a parameter
  (`$M.x.dup[$add.ref($pK, off)] == 0` in step 2,
  `$M.x[$add.ref($pK, off)] == $M.x.shadow[$add.ref($pK.shadow, off)]` in step 3),
  checked at every call. A caller demands what these read, so a caller that
  is a contract too restates them in turn, up to the entry. A cell demanded
  this way never makes an earlier write relevant: if something overwrites it,
  the clause fails at the call and is dropped;
- `ensures {:si} ...`: a frame per memory region whose written buffers have a
  known extent, and the same frame as `assert {:frame_inv}` at each loop head
  (against snapshot locals `sel.*` taken at entry);
- `ensures {:si_ret} ...`: only with `--ret-policy ensures`, a public return
  value when only its result is needed. By default (`--ret-policy inline`) a
  procedure whose result is needed is inlined instead.

Its body stays as an `implementation`, so its own obligations are still
checked, once, under its preconditions.

## Line numbers

The rewrite is line-preserving, as `bpltool summarize` in `slicing/incslice`:
- the contract goes on the declaration line;
- the `{` line becomes `implementation <signature> {`;
- snapshot locals and frame invariants are appended to existing lines.

The step-2 error lines therefore still index `decrypt-tmp.bpl`, which
`trans_bool_to_shadow` relies on.

## The round loop

`rounds.py` removes each added clause that Boogie reports as failed, and the
loop repeats, which is the same fixpoint CT-Prover computes for bam's loop
invariants. Each kind of clause is found in the report as follows:

| clause | how it shows in the report |
|---|---|
| frame invariant | a failed loop invariant, or a failed plain assertion, on a line with `{:frame_inv}` |
| `requires {:si}` | "A precondition for this call might not hold"; the related location is the clause |
| `ensures {:si}` | "A postcondition might not hold"; the related location is the clause |

In the last run every remaining clause is checked, so nothing is assumed
that is not also checked.

A failed public-return postcondition is handled differently. It also puts
its procedure in `<e>-<stage>-si-promote.txt`, and the stage is redone from
`<e>-<stage>-0-full.bpl` with that procedure inlined, at most 6 times.
Added clauses never enter `errorline.txt`.

## Facts about memory

An obligation inside a contract procedure only knows what the contract's
`requires` say. Without the memory-cell clauses (`--no-cell-requires`) it
loses every fact the entry knows about memory, such as a field `public_in`
makes public, and four cases get extra alarms (see the checks below). The
tests in `tests/` are minimal versions of them, and `tests/run.sh` runs each
through the round loop with and without the cell clauses:

| test | from | shape |
|---|---|---|
| `memfact.bpl` | toy `toy_priv.c:20` | the contract branches on a field the entry made public |
| `memfact_loop.bpl` | P4_3 `aes_core.c:1748`, P4_4 `:1556` | the same, through a loop counter and bam's loop invariant |
| `memfact_chain.bpl` | P6_17 `des_tab.c:251` | one contract loads the field and passes it to another, which branches on it |

Cells at an unknown offset (a buffer read in a loop) and cells reached
through a global are not restated. `--context-budget N` inlines the call
paths to the procedures with the most obligations while the frame estimate
stays within N frames.

## Checks (2026-11-02)

The full report, with the four large cases and the per-case alarm sets, is
`results/REPORT.md`.

The whole pipeline (`vfct_find_bug.py`, stock and with `--selinline`) on the
Table 3 cases that finish (all but P5_1, P6_5, P6_16, P6_19) and the toy.
Alarms are the source locations (file:line:col) of the failed assertions in
the last run of each step. All 24 runs ran at the same time on one machine, so
the small cases' times include that load.

| case | stock wall / MB | selective wall / MB | step 2 / step 3 alarms, stock | selective, default | `--no-cell-requires` |
|---|---|---|---|---|---|
| P4_3 | 56 s / 164 | 83 s / 158 | 49 / 49 | same sets | +1 `aes_core.c:1748:13` |
| P4_4 | 54 s / 153 | 79 s / 152 | 49 / 49 | same sets | +1 `aes_core.c:1556:13` |
| P5_11 | 38 s / 142 | 85 s / 140 | 4 / 4 | same sets | same sets |
| P6_1 | 19 s / 119 | 55 s / 120 | 1 / 1 | same sets | same sets |
| P6_2 | 16 s / 113 | 49 s / 116 | 1 / 1 | same sets | same sets |
| P6_13 | 18 s / 119 | 45 s / 119 | 4 / 4 | same sets | same sets |
| P6_14 | 28 s / 131 | 63 s / 129 | 34 / 34 | same sets | same sets |
| P6_15 | 29 s / 131 | 66 s / 132 | 34 / 34 | same sets | same sets |
| P6_17 | 22 s / 128 | 76 s / 131 | 8 / 8 | same sets | +1 `des_tab.c:251:2` |
| P6_18 | 20 s / 127 | 70 s / 131 | 8 / 8 | same sets | same sets |
| P6_27 | 528 s / 989 | 96 s / 127 | 59 / 59 | same sets | same sets |
| toy | 29 s / 110 | 51 s / 113 | 5 / 4 | same sets | +2 `toy_priv.c:20:6`, `:25:18` |

`--ret-policy ensures` gives the stock sets on every case too.

`bech/toy/RSA/run-selective-inline.log` is the toy run with the default
options; `run.log` is the stock run.
