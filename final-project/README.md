# Selective inlining for CT-Prover (CSEC 759 final project)

This branch extends [CT-Prover](https://github.com/S3L-official/CT_Prover)
(Cai, Song, Chen, *Towards Efficient Verification of Constant-Time
Cryptographic Implementations*, FSE 2024), a verifier for constant-time
cryptographic code.

CT-Prover checks steps 2 and 3 with Boogie on one program in which every
procedure is inlined. On four RSA programs of the paper's Table 3 this program
gets too large, and the tool gives no answer in 6 hours. This project adds a step
before every Boogie call. For each procedure, the step decides whether it stays
inlined or whether Boogie verifies it once, on its own, against a contract. No
assertion is removed, so a wrong decision can only add alarms.

The report is [`report/report.pdf`](report/report.pdf). The talk slides are
[`presentation/slides.pdf`](presentation/slides.pdf).

## Main results

| Program | Stock CT-Prover | With selective inlining |
|---|---|---|
| P5_1 Mbed TLS RSA decrypt | no result in 6 h (19,258 inlined bodies) | 199 s, 193 bodies, 42 alarm locations incl. the known leak `bignum.c:1793` |
| P6_5, P6_16, P6_19 BearSSL RSA | killed at 6 h in step 3 | 2943 to 4036 s, step-2 alarms identical to stock |
| P6_27 BearSSL RSA decrypt | 6647 s, 926 MB | 41 s, 122 MB, one extra step-3 alarm |
| 10 small AES and DES programs | 20 to 67 s | 21 to 85 s, identical alarms |

- **All 15 programs finish.** On the 11 programs where stock finishes, the
  alarms are the same, except for one location.
- **Precision is lost on some new programs.** On five of seven new programs,
  context behind a second pointer (for example `s->s3->flags`) gives extra
  alarms. The option `--context-budget 100` restores the stock results on all
  five.

The project also contains two fixes to the baseline:

- **The step-2 product for `x = c ? a : b`.** BAM set the taint of `x` to 0 even
  when `c` is secret. Because of this, a real leak in libgcrypt 1.6.3 was missed.
  With the fix it is reported.
- **Public-memory candidate loop invariants.** These remove 11 of 13 false
  alarms on the libgcrypt benchmark.

## Where things are

| Path | Content |
|---|---|
| `script/selective_inline/` | The new step. It holds `apply.py` (the per-procedure decision and contracts), `demand.py` (footprints and backward demand), `contracts.py`, `footprints.py`, `bpl.py` (Boogie parser) and `rounds.py` (the invariant loop, which also drops unproved contract clauses). [`README.md`](../script/selective_inline/README.md) explains the options. |
| `script/selective_inline/tests/` | Small Boogie programs that show the precision cases (`run.sh`). |
| `script/selective_inline/results/` | Earlier results on the Table 3 programs and P5_1 step 3 (`REPORT.md`). |
| `script/vfct_analysis/vfct_find_bug.py`, `findbuginboogie.py` | The authors' driver with the flag `--selinline`. Without the flag it runs the stock commands. |
| `script/vfct_analysis/public_mem_inv.py` | Public-memory candidate invariants, on by default (`PUBMEM_INV = True` in `vfct_find_bug.py`). |
| `bam/bam-7/.../shadowing.rb` | The select fix for the step-2 product. |
| `bam/bam-991/.../process_mark.rb` | The step-3 product keeps the proved public-memory candidates. |
| `bech/libgcrypt/` | New benchmark: libgcrypt 1.6.3 (leaks) and 1.8.2 (masked swap), with [`README.md`](../bech/libgcrypt/README.md). |
| `bech/toy/` | A small RSA program on which every CT-Prover step fires; `RSA/run.log` and `RSA/run-selective-inline.log` show the commands. |
| `final-project/results/` | Final evaluation: scripts, `RESULTS.md`, `results.csv`, `results.json`, `table_selective.txt`. |
| `final-project/report/` | Report source (`report.tex`, `make` rebuilds the PDF and the chart). |
| `final-project/presentation/` | Slides of the talk (`slides.pdf`). |
| `reproduce/`, `TABLE3_RESULTS.md`, `SINGLE_CASE.md` | Build instructions and the reproduction of the paper's Table 3 that serves as the baseline. |

## Install

Follow [`reproduce/README.md`](../reproduce/README.md). It covers the two conda
environments (LLVM 12 for SMACK, LLVM 13 for Phasar and SVF), Boogie 2.9.6,
Z3 4.8.12, and building SVF, Phasar and SMACK. The new step is plain Python 3 and
needs nothing else.

## Run

Inside a benchmark folder, with the `ctprover` environment active and the
`PATH` set as in `reproduce/README.md`:

```bash
export CT_ROOT=/path/to/this/repository
cd $CT_ROOT/bech/toy/RSA                      # about 15 s; or e.g. bech/BearSSL/RSA_i32 (P6_27)
python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py               # stock CT-Prover
python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py --selinline   # with selective inlining
CT_SI_OPTS="--context-budget 100" \
  python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py --selinline # with options for apply.py
```

Outputs go to `one_and_two_and_three/` in that folder. They include the Boogie
programs, the Boogie reports of every round and `<entry>-<stage>-si.log`, which
lists the inlined procedures and the contracts. The alarm locations of the last
round of each step can be listed with:

```bash
python3 $CT_ROOT/script/selective_inline/results/scripts/alarms.py .
```

Running in the benchmark folders overwrites tracked outputs. To keep the
checkout clean, run in a copy, as the evaluation scripts do.

## Reproduce the evaluation

`final-project/results/run_one.sh <mode> <name> <lib/dir> <stem>` runs the
whole pipeline on a copy of one benchmark. The modes are:

- `stock`: no flag.
- `si`: `--selinline`.
- `sie`: `--ret-policy ensures`.
- `sib`: `--context-budget 100`.
- `sienp` and `sinp`: without the public-memory candidates.

The other scripts:

- `run_p51.sh sie` runs P5_1 from the authors' SMACK output. In our environment
  Phasar finds no taint on P5_1 (see the report, section 5).
- `jobs*.txt` list the runs of the campaign, and `launch.sh` starts them in
  parallel.
- `summarize.py` rebuilds `results.csv` and `results.json` from the run folders.

The raw run folders (2.8 GB) are not in the repository.
`results/run-outputs.tar.xz` (7.6 MB) holds the part needed to check every
alarm claim. For each of the 205 runs it has the Boogie reports of every round
(`<entry>-bool*.txt`, `<entry>-shadow*.txt`), the Boogie program of the last
round of each step, `run.log`, the step-1 taint output and the `-si.log`
decision files. The other Boogie programs and the LLVM files are left out.
To list the alarms from these files and rebuild the tables:

```bash
cd final-project/results
tar -xJf run-outputs.tar.xz       # creates stock/ si/ sie/ sib/ sienp/ sinp/
python3 summarize.py              # rebuilds results.json and results.csv
python3 ../../script/selective_inline/results/scripts/alarms.py sie/P6_27/BearSSL/RSA_i32
```

The rebuilt `results.json` is identical to the committed one.

Each run has a 6 h cap. Stock runs of P5_1, P6_5, P6_16 and P6_19 hit that cap,
and stock P5_1 can use several hundred GB of memory. Times in the report come
from one run each on a shared machine.

## Limitations

The report gives the details.

- Contracts cannot name memory behind a second pointer, so the new programs
  above get extra alarms.
- The large RSA programs need extra options (`--ret-policy ensures`, and for
  P5_1 also `--no-local-demand`).
- On P6_5, P6_16 and P6_19, step 3 now finishes but reports the step-2 alarm set.
