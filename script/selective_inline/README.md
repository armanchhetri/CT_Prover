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

It is on by default on this branch. Settings:

| variable | effect |
|---|---|
| `CT_SELECTIVE_INLINE=0` | stock pipeline (same commands and files as before) |
| `CT_SI_OPTS="..."` | extra options for `apply.py`, for example `--context-budget 100` or `--no-local-demand` |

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
  (`$pK.dup == 0` in step 2, `$pK == $pK.shadow` in step 3), checked at every call;
- `ensures {:si} ...`: a frame per memory region whose written buffers have a
  known extent, and the same frame as `assert {:frame_inv}` at each loop head
  (against snapshot locals `sel.*` taken at entry);
- `ensures {:si_ret} ...`: with `--ret-policy ensures` (the default), a public
  return value when only its result is needed.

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

## Known precision limit

A restated precondition can only talk about parameters. An obligation inside
a contract procedure loses any fact that the entry knows about memory, such as
a field `public_in` makes public. On the toy, `toy_priv.c:20` and `:25:18` are
then reported, although the stock run proves them. `--context-budget N`
inlines the call paths to the procedures with the most obligations while the
frame estimate stays within N frames, and with N = 100 the toy matches the
stock run.

## Checks (2026-10-30)

The whole pipeline (`vfct_find_bug.py`), with the default options unless noted:

| case | mode | step 2 | step 3 | wall | peak memory | alarm locations (file:line:col), step 2 / step 3 |
|---|---|---|---|---|---|---|
| toy | stock (`CT_SELECTIVE_INLINE=0`) | 2 rounds | 2 rounds | 15 s | | 5 / 4; files identical to the stock run |
| toy | selective | 3 rounds, 3 contracts | 3 rounds | 15 s | | 7 / 6 (2 extra: the precision limit above) |
| toy | selective, `--context-budget 100` | 2 rounds, 1 contract | 2 rounds | 15 s | | 5 / 4, the stock sets |
| P6_27 BearSSL RSA i32 | stock | 4 rounds, 127 s | 3 rounds, 401 s | 8 min 49 s | 1.0 GB | 59 / 59 |
| P6_27 | selective | 4 rounds, 15 s (4 inlined, 41 contracts) | 4 rounds, 17 s | 32 s | 127 MB | 59 / 59, the stock sets |

`bech/toy/RSA/run-selective-inline.log` is the toy run with the default
options; `run.log` is the stock run.
