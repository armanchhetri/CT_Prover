# Selective inlining, campaign of 2026-11-16

Tool at commit 3f2f2988 (bam-7 select fix and public-memory candidates on).
Runs of the whole pipeline (`vfct_find_bug.py`) in copies of the bench folders,
started 15:40 with up to 48 runs in parallel on the shared 190-core machine; the
campaign was stopped by hand at about 17:35 (stock arms and the large cases were
still running). Raw outputs were in `<mode>/<case>/...` (2.8 GB, not in the repository;
`run_one.sh` and `run_p51.sh` recreate them); `table_selective.txt` is the
table below with all columns; `summarize.py`, `results.csv`.

Modes: `stock` (no `--selinline`), `si` (default, `--ret-policy inline`),
`sie` (`--ret-policy ensures`), `sib` (`--context-budget 100`), `sienp`/`sinp`
(sie/si with `PUBMEM_INV = False`, driver copy in `nopub/`).
Boogie = sum of Boogie run times of both steps (`veriftime.txt`). Alarms =
file:line:col of failing assertions in the last run of each step.

Only cases whose step-1 taint count is not 0 are kept: on the others selective
inlining has nothing to do (the obligations are trivial).

Side finding: Phasar's report ends without a newline, so the driver's
`lines[6][:-1]` reads "" instead of "0" and steps 2 and 3 run even when the
taint count is 0 (trivially, 0 alarms).

## 1. Same run, both arms (stock finished in this campaign)

| case | stock wall s / Boogie s / MB | selective (mode) wall / Boogie / MB | inlined / contracts | alarms vs stock |
|---|---|---|---|---|
| P4_3 | 67 / 40 / 164 | si 40 / 13 / 161 | 0 / 1 | same |
| P4_4 | 63 / 37 / 159 | si 39 / 11 / 154 | 0 / 1 | same |
| P6_1 | 24 / 6 / 120 | si 29 / 9 / 119 | 2 / 6 | same |
| P6_2 | 20 / 4 / 112 | si 23 / 7 / 111 | 2 / 5 | same |
| P6_13 | 20 / 3 / 119 | si 21 / 2 / 119 | 2 / 1 | same |
| P6_14 | 30 / 10 / 130 | si 30 / 9 / 129 | 1 / 3 | same |
| P6_15 | 32 / 11 / 131 | si 30 / 9 / 129 | 1 / 3 | same |
| P6_17 | 34 / 13 / 129 | si 39 / 18 / 130 | 3 / 8 | same |
| P6_18 | 24 / 4 / 128 | si 36 / 14 / 131 | 3 / 8 | same |
| P6_27 | 6647 / 6625 / 926 | si 41 / 20 / 122 | 4 / 41 | step 2 same; step 3 +1 (`i32_reduce.c:50:3`) |
| OpenSSL tls1_cbc | 16 / 1 / 111 | si 19 / 2 / 112 | 4 / 9 | +3 (stock proves it) |
| | | sib 13 / 1 / 111 | 5 / 8 | same |
| libsodium ChaCha20 | 33 / 3 / 249 | si 43 / 16 / 248 | 3 / 6 | +8 (stock proves it) |
| | | sib 23 / 2 / 249 | 7 / 2 | same |
| libsodium Poly1305 | 24 / 6 / 133 | si 30 / 12 / 115 | 2 / 8 | +11 |
| | | sib 24 / 6 / 133 | 8 / 2 | same |
| libgcrypt EC_163 | 20 / 3 / 116 | si 24 / 5 / 116 | 6 / 8 | +7 |
| | | sib 22 / 5 / 115 | 7 / 7 | same |
| libgcrypt EC_182 | 39 / 20 / 126 | si 24 / 5 / 116 | 6 / 9 | +7 |
| | | sib 23 / 5 / 115 | 7 / 8 | same |
| Tongsuo curve25519 derive_pub_key | 141 / 39 / 4116 | sie 168 / 65 / 546 | 4 / 26 | same (0) |

sie gives the same alarm sets as si on every row above (`table_selective.txt`).
The extra alarms do not depend on the return policy or on the public-memory
candidates (sienp / sinp give the same counts). They are obligations inside a
contract whose context is memory reached through more than one pointer
(`s->s3->flags` in tls1_cbc) or a one-run fact; `--context-budget 100` inlines
the call path and gives the stock sets on all five.

P6_27 stock: the third step-3 Boogie run took 6153 s (528 s for the whole
pipeline on 11-02, before the public-memory candidates). One run under load.

## 2. Selective only (stock killed or never finishes)

| case | selective (sie) wall / Boogie / MB | inlined / contracts | alarms step 2 / 3 | stock reference |
|---|---|---|---|---|
| P5_1 (authors' input, `--no-local-demand`) | 199 / 188 / 210 | 6 / 73 | 42 file:line both steps, incl. bignum.c:1793 | never finishes step 2 (A1, A2, 11-04) |
| libsodium Auth | 131 / 28 / 337 | 4 / 14 | 7 / 7 | paper 949 s |
| libsodium Sha256 | 128 / 26 / 330 | 3 / 11 | 7 / 7 | paper 193 s |
| libsodium Sha512 | 171 / 32 / 436 | 3 / 11 | 7 / 7 | paper 379 s |
| Mbed TLS AES | 429 / 375 / 267 | 4 / 10 | 38 / 38 | paper 73 s |
| libsodium Aead | 344 / 306 / 337 | 3 / 25 | 8 / 8 | paper 18 s |

Paper times are from the authors' machine (`bech/totaltime.csv`, column 1+2+3), not comparable.
P5_1: same 42 locations as on 11-04; Boogie time 188 s against 55 s then,
because of the 1058 public-memory candidates.

P6_5, P6_16, P6_19 were stopped before step 3 finished in both arms. The last
complete selective runs are those of 11-04 (before the public-memory candidates):
3316, 2943, 4036 s whole pipeline, stock sets in step 2, step 3 = step 2 set;
stock killed at 6 h in step 3.
