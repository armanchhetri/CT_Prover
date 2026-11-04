# Selective inlining against the stock pipeline

Runs of the whole pipeline (`vfct_find_bug.py`), stock and with `--selinline`,
on the same inputs. An alarm is the source location (file:line:col) of a
failed assertion in the last Boogie run of a step; other failures
(preconditions, loop invariants) are not counted. `scripts/alarms.py` reads
them from a run directory and `scripts/compare.py` compares two runs.

## 1. The 11 Table 3 cases that finish, and the toy (2026-11-02)

All cases except P5_1, P6_5, P6_16 and P6_19. All 24 runs ran at the same
time on one machine (190 cores), so the small cases' times include that load.

| case | stock wall / peak MB | selective wall / peak MB | alarms step 2 / step 3 (stock) | selective, default | `--no-cell-requires` |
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

`--ret-policy ensures` (a needed result stays a contract with a public-return
ensures) gives the stock sets on every case, with and without the cell
requires the same as the default.

Boogie runs per step (step 2 / step 3), stock against selective:

| case | stock | selective | inlined / contracts (step 2; step 3) |
|---|---|---|---|
| P4_3, P4_4 | 2 / 2 | 2 / 2 | 0 / 1 |
| P5_11 | 2 / 2 | 3 / 4 | 7 / 1 |
| P6_1 | 1 / 1 | 3 / 3 | 2 / 6 |
| P6_2 | 1 / 1 | 3 / 3 | 2 / 5 |
| P6_13 | 1 / 1 | 1 / 1 | 2 / 1 |
| P6_14, P6_15 | 2 / 2 | 2 / 3 | 1 / 3; 2 / 2 |
| P6_17 | 1 / 1 | 4 / 5 | 3 / 8; 4 / 7 |
| P6_18 | 1 / 1 | 3 / 4 | 3 / 8; 4 / 7 |
| P6_27 | 4 / 3 | 5 / 5 | 4 / 41 |
| toy | 2 / 2 | 4 / 4 | 0 / 3 |

The extra runs come from the added clauses Boogie could not verify: each
round drops them and runs again. On the small cases this is most of the
extra time. On P6_27 every run is short, so the extra rounds cost little.

### Why `--no-cell-requires` loses precision

In every case the entry's `public_in` makes a field public, and the
obligation sits in a contract procedure whose `requires` say nothing about
that field. The tests in `../tests/` are minimal versions of them:

- `memfact.bpl` (toy): the contract branches on the field.
- `memfact_loop.bpl` (P4_3, P4_4): the field is the AES round count
  `r = key->rounds >> 1`, and the branch is `if (--r == 0)`. bam's loop
  invariant on `r` fails on entry, the round loop drops it, and the branch
  becomes an alarm.
- `memfact_chain.bpl` (P6_17): `br_des_tab_cbcdec_run` loads
  `ctx->num_rounds` and passes it to `br_des_tab_process_block`, which loops
  on it. The parameter `requires` of `process_block` fails at the call.

The default restates such cells as `requires {:si}` on the contract, so
none of these alarms appear.

### Files

- `table3-small/<config>/<case>.json`: both alarm sets (`stock`, `si`), the
  other failures, rounds, wall time and peak memory. The configs are
  `default`, `no-cell-requires`, `ret-ensures` and
  `ret-ensures-no-cell-requires`. The stock entry is the same run in each.
- `table3-small/default/decisions.txt`: the first line of each
  `<e>-<stage>-si.log`.
- `scripts/`: `run_case.sh` (one case, stock or selective, in a copy of the
  bench directory), `cases.txt`, `cases_big.txt`, `alarms.py`, `compare.py`.

To redo a row: `scripts/run_case.sh stock P6_17 BearSSL/DES_table cbc_decrypt OUT`,
the same with `si`, then `scripts/compare.py OUT`.

## 2. The four cases the stock pipeline does not finish (2026-11-04)

P5_1, P6_5, P6_16 and P6_19, the whole pipeline from the C sources with
`--selinline`, once with the default options and once with
`--ret-policy ensures`. The 8 runs ran at the same time, with a 6 h cap per
run, the same cap as the stock baseline of 2026-10-08
(`reproduce/runlogs/isolated-sites-baseline`, on isolated-sites).

The earlier runs to compare with are on the branch isolated-sites:
- the stock step-2 alarm sets and the prototype configurations `c1`
  (`--ret-policy ensures`, no cell requires), `c2` and `c3` (`c1` with a
  context budget) in `slicing/selective-inline/results` (RESULTS.md there);
- the stock 6 h runs, which finish step 2 on P6_5, P6_16 and P6_19 in
  1310, 3238 and 4162 s and never finish step 3. P5_1 never finishes its
  first Boogie run in step 2.

The earlier sets are file:line only, so the column is dropped for the
comparison. `earlier-prototype.json` holds them.

| case | run | step 2 | step 3 | whole pipeline |
|---|---|---|---|---|
| P6_5 | `--ret-policy ensures` | 524 s, 9 rounds, 71 alarms = stock | 2772 s, 14 rounds, 71 = the step-2 set | 3316 s, 608 MB |
| P6_5 | default | 14,480 s, 10 rounds, 71 = stock | 3 rounds by the cap | killed at 6 h |
| P6_16 | `--ret-policy ensures` | 514 s, 9 rounds, 72 = stock | 2408 s, 14 rounds, 72 = the step-2 set | 2943 s, 595 MB |
| P6_16 | default | 1371 s, 9 rounds, 72 = stock | 7 rounds by the cap | killed at 6 h |
| P6_19 | `--ret-policy ensures` | 583 s, 9 rounds, 70 = stock | 3430 s, 14 rounds, 70 = the step-2 set | 4036 s, 479 MB |
| P6_19 | default | 1697 s, 9 rounds, 70 = stock | 5 rounds by the cap | killed at 6 h |
| P5_1 | `--ret-policy ensures` | did not finish (see below) | | killed at 6 h, 17 GB |
| P5_1 | default | did not finish (see below) | | stopped by hand at 366 GB |

Step-2 times are the sums of the Boogie runs in `vrtime-use.txt`.

### What the cell requires changed

The prototype `c1` had 14 extra alarms on each sign case (P6_16: 86 against
72, P6_19: 84 against 70), all in `br_rsa_pkcs1_sig_pad`, which reads the
hash and OID bytes the entry makes public. With the cell requires the same
policy gives exactly the stock step-2 sets, so those 14 alarms are gone. The
prototype needed a context budget (`c3`) to remove them, at 1942 and 2115 s
for step 2; now step 2 takes about 520 to 580 s.

### Step 3

With `--ret-policy ensures` all three BearSSL cases finish step 3, and the
step-3 alarm set equals the step-2 set, as in the earlier observation in
`reproduce/ROUND_REDUCTION.md`. The prototype `c1` finished step 3 on P6_5 and
P6_16 with the same sets (71, 72). On P6_19 it reported 41, but that run used
the step-3 input of run 1 (before the bam-5 alignment fix), so it is not
comparable; this run builds that input from step 2.

### Why the default policy is slower here

By default a procedure whose result is needed is inlined. On these cases
that inlines 45 to 53 procedures (frame estimate 539 to 823, about the stock
size), against 23 or 24 with `--ret-policy ensures` (177 to 211). Step 3
rounds then take about 4000 s each, as in the stock pipeline. On P6_5, round
2 of step 2 took 13,096 s, while the rounds before and after took about
2 min: z3 ran on one query for 3.6 h, past Boogie's `/timeLimit 3600`.

### P5_1

The two runs below start from the C sources, and in this environment Phasar
finds no taint on P5_1 ("all taint position! 0", see
`bech/Mbed-tls/RSA/one_and_two_and_three.step2/PROVENANCE.md` on
isolated-sites). Their programs have no tainted values, so every obligation
holds trivially and their alarm sets would mean nothing. Running the
pipeline from C with `--ret-policy ensures --no-local-demand` confirms it:
both steps in 153 s and one alarm, `stdlib.c:33`.

- Default: 69 inlined, 10 contracts, frame estimate 17,114 (stock 21,267).
  Round 0 of step 2 finished in 9409 s, which the stock pipeline never does.
  Round 1 reached 366 GB of memory on a shared 503 GB machine and I stopped it.
- `--ret-policy ensures`: 42 inlined, 37 contracts at first. Round 0 took
  10,431 s, round 1 2669 s (35 procedures verified, 6 errors), round 2
  3690 s (37 verified, 1 time out). The public-return ensures of
  `mpi_bigendian_to_host` and `devirtbounce` failed, so the stage restarted
  with those two inlined (44 inlined, 35 contracts, frame estimate 2453), and
  the cap stopped it in that restart's round 0. No step-2 alarm set.

The prototype finished P5_1 step 2 in 13 s only with `--no-local-demand`
(`c2`, 194 frames, 59 alarms), which the pipeline runs above do not use.

### P5_1 steps 2 and 3 on the authors' input (2026-11-04)

The usable P5_1 input is the authors' `decrypt.bpl` (SMACK output with their
Phasar taint, 501 tainted values). From it, bam-7 gives
`decrypt-bool-0.bpl` (identical to `one_and_two_and_three.step2`), and the
patched bam-5 gives `decrypt-tmp.bpl`, which is line-aligned with it.
`P5_1-authors-input/driver.py` runs the pipeline's own `findbuginboogie`
(steps 2 and 3, with `--selinline`) on these two files, with
`CT_SI_OPTS="--ret-policy ensures --no-local-demand"`:

| | step 2 | step 3 |
|---|---|---|
| decision | 6 inlined, 73 contracts, frame estimate 193 | the same |
| Boogie rounds | 5, 19 s | 5, 36 s |
| alarms (file:line) | 42 | 42, the same set |

The whole run took 63 s and 180 MB. This is the first time step 3 has run on
P5_1; the stock pipeline does not finish the first Boogie run of step 2. The
known leak `bignum.c:1793` is an alarm in both steps. As on the BearSSL
cases, step 3 removes no alarm.

Against the prototype `c2` (59 alarms): its 38 direct alarms are all among
the 42, and 4 more (`bignum.c:1154`, `:1198`, `:1209`, `bignum_core.c:43`)
were among its 26 locations counted through a failed precondition. The other
17 of those 26 are not alarms here. The prototype counted every obligation
after a failed precondition as an alarm; the round loop instead drops the
failed clause and checks again, and in the last run Boogie proves those 17.

What step 2 clears: Phasar marks 48 tainted positions, and bam turns them
into 501 obligations at 126 source locations. Step 2 proves 455 of the 501;
the 46 that fail are at the 42 alarm locations, so 84 locations are cleared.
Step 3 keeps 53 obligations (47 locations), proves 7 of them, and the
locations it clears are not among the 42.

Checks that the speed does not come from a vacuous proof:
- the last run of each step has no `free` clause, no `assume false` and no
  time-out, and every added `requires`/`ensures` is checked in it;
- each obligation `assert ($nondet ==> e)` replaced by
  `assert ($nondet ==> false)` in the last program of each step: all 501
  (step 2) and all 53 (step 3) fail, so every obligation is reachable under
  the contracts and none is proved because its path is cut off.

The speed comes from the size: 193 frames, and 73 contracts each verified on
its own, against one entry with 21,267 inlined frames in the stock run.

The cell requires do not change P5_1: step 2 with `--no-cell-requires`
gives the same 42. The 8 cell clauses all state that a limb word `X->p[0]`
is public, which is false, so each fails at a call and is dropped.

### Files

- `table3-large/<case>.json`: the alarm sets of both runs and the earlier
  ones; `compare.txt` is the output of `scripts/cmp_big.py`;
  `decisions.txt` the decision summary of each stage.
- `table3-large/P5_1-authors-input/`: the driver and run script, the alarm
  sets of both steps, `step2-only.sh` (apply.py and the round loop on the
  step-2 input alone) and its `--no-cell-requires` result.
