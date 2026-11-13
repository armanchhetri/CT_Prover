# libgcrypt Edwards scalar multiplication: balanced branch vs. masked swap

Question: CT-Prover should report a secret branch even when both sides take
the same time (libgcrypt 1.6.3), and should prove the masked swap that
replaced it (libgcrypt 1.8.2), using step 3 where taint alone is not enough.

Short answer from the stock run (2026-11-04, `vfct_find_bug.py`, no
unrolling in Boogie): neither happens. All three cases end with the same 13
sites, none of them the 1.6.3 branch. Section 4 has the results and section 5
the causes. One cause, the select rule in bam-7 (5.2), is a soundness bug.
It is now fixed, and with the fix the 1.6.3 branch is reported (section 4.1).
Adding candidate invariants for public memory cells (5.1) removes 11 of the
13 stock failing asserts; `EC_182` is left with 3, all from the harness or
the encoding (section 4.2).

There was no libgcrypt benchmark in `bech/` before this one.

## 1. What the code is

`src/` holds a cut-down `_gcry_mpi_ec_mul_point`, Edwards model, secure-memory
path, with the helpers it calls.

| File | Content | Source |
|---|---|---|
| `src/gcry_toy.h` | `struct gcry_mpi`, `mpi_point_struct`, `mpi_is_secure`, `mpi_is_opaque` | libgcrypt 1.8.2 `src/mpi.h`, limbs inline instead of a pointer |
| `src/gcry_mpi.c` | `_gcry_mpi_normalize`, `_gcry_mpi_get_nbits`, `_gcry_mpi_test_bit`, `_gcry_mpi_swap_cond` | copied from 1.8.2 `mpi/mpi-bit.c`, `mpi/mpiutil.c` |
| | `_gcry_mpi_set_ui` | simplified (no allocation) |
| | `toy_clz` (as `count_leading_zeros`) | **not libgcrypt**, see 3 |
| `src/gcry_ec.c` | `ec_mul_point_163`: dummy add, then `if (mpi_test_bit (scalar, j)) point_set (...)` | 1.6.3 `mpi/ec.c` |
| | `ec_mul_point_182`: dummy add, then `point_swap_cond (result, &tmppnt, mpi_test_bit (scalar, j))` | 1.8.2 `mpi/ec.c` |
| | `ec_dup_point`, `ec_add_points` | **stubs**, see 3 |

Sizes: 32-bit limbs, the scalar is one limb (so the main loop runs at most 32
times), and each coordinate is two limbs.

Source lines used below:

| Site | Code |
|---|---|
| `gcry_mpi.c:43` | `_gcry_mpi_normalize` loop `while (a->nlimbs && !a->d[a->nlimbs-1])`, body `a->nlimbs--` |
| `gcry_mpi.c:58`, `:60` | `_gcry_mpi_get_nbits`: `if (a->nlimbs)`, `if (alimb)` |
| `gcry_mpi.c:81` | `_gcry_mpi_test_bit`: `if (limbno >= a->nlimbs)` |
| `gcry_ec.c:102` / `:140` | `if (mpi_is_secure (scalar))` (163 / 182) |
| `gcry_ec.c:109` / `:147` | secure-path loop `j >= 0` |
| `gcry_ec.c:113` | 1.6.3 balanced branch `if (mpi_test_bit (scalar, j))` |
| `gcry_ec.c:119`, `:122` / `:156`, `:159` | non-secure path loop and bit test |

## 2. Cases

Each folder has `mul.c` (`mul_wrapper` for SMACK/BAM, `mul_wrapper_t` for
Phasar), `mul.json` (taint source: parameter 1, `scalar`) and `compile.sh`.
`config.json` sets UNROLL and LOOPLIMIT to 40, above the 32 iterations. These
only affect SMACK's translation; Boogie checks loops with invariants, as in
every other benchmark.

All wrappers: `scalar` header fields (`alloced`, `nlimbs`, `sign`, `flags`) are
public; `scalar->d[]` is secret; the base point is public;
`assume(scalar->flags == GCRYMPI_FLAG_SECURE)`, so only the constant-time path
is reachable.

| Folder | Function | Clamping assumption | Purpose |
|---|---|---|---|
| `EC_163` | `ec_mul_point_163` | yes | balanced branch, the leak should be reported |
| `EC_182` | `ec_mul_point_182` | yes | masked swap, should be proved |
| `EC_182_noclamp` | `ec_mul_point_182` | no | the bit length of an unclamped scalar leaks; the swap should still not be reported |

Clamping is EdDSA's (top bit cleared, next bit set) scaled to 32 bits:
`0x40000000 <= scalar->d[0] <= 0x7fffffff`, so `nbits` is always 31.

## 3. Modeling choices and limits

- **Stub arithmetic.** `ec_dup_point` and `ec_add_points` are fixed-size,
  branch-free and keep `nlimbs` constant. libgcrypt's real field arithmetic
  works on normalized lengths (`nlimbs`) and is not modeled. These cases test
  the ladder (loop, bit test, swap), not the MPI layer.
- **`toy_clz`.** In libgcrypt, `count_leading_zeros` is one `bsr` instruction
  on x86-64. This C version sums comparisons and uses no shifts or masks,
  because SMACK's integer encoding leaves those uninterpreted
  (`LIMITATION_BITWISE_ENCODING.md`). All constants are below 2^31.
- **What the encoding still hides.** The swap computes `mask & (a ^ b)` with
  uninterpreted `$and`/`$xor`. Those values only flow into data. The
  `flags & 1` test in `mpi_is_secure` is also uninterpreted, see 5.4.
- **Checked in the IR:** `_gcry_mpi_test_bit`'s `?: 1 : 0` is a `select`
  (`mul.ll`), not a branch. Its only branch is `limbno >= a->nlimbs`.

## 4. Results (stock pipeline)

Run time is about 19 s per case. Site counts:

| | Step 1 (taint) | Step 2 (bool, `mul-bool1.txt`) | Step 3 (shadow, `mul-shadow1.txt`) |
|---|---|---|---|
| `EC_163` | 15 | 13 | 13 |
| `EC_182` | 14 | 13 | 13 |
| `EC_182_noclamp` | 14 | 13 | 13 |

The 13 failing asserts after step 3 are the same in all three cases (line
numbers of 163 in brackets):

| Site | Asserts | Real leak? |
|---|---|---|
| `gcry_ec.c:140` [102] `mpi_is_secure`, reads public `flags` | 1 | no |
| `gcry_ec.c:147` [109] secure loop | 3 | no (clamped cases) |
| `gcry_ec.c:156` [119] non-secure loop | 3 | no, path unreachable |
| `gcry_mpi.c:43` normalize loop | 2 | only in `EC_182_noclamp` |
| `gcry_mpi.c:58` `if (a->nlimbs)`, public | 1 | no |
| `gcry_mpi.c:60` `if (alimb)` | 1 | only in `EC_182_noclamp` |
| `gcry_mpi.c:81` `limbno >= a->nlimbs`, public | 2 | no |

Against the predictions:

| Case | Expected | Got |
|---|---|---|
| `EC_163` | report `gcry_ec.c:113` | 13 sites, **113 not among them** |
| `EC_182` | proved | 13 sites, all false alarms |
| `EC_182_noclamp` | report bit-length sites 43, 60 (and the loop) | 13 sites, including 43 and 60 |

So as run, the tool cannot tell the three programs apart. Its verdict is
"not constant-time" for all three, which is correct for 163 and noclamp, but
for 163 the real site is missing from the report.

These outputs are kept in `*/one_and_two_and_three.prev.selectbug/` and
`*/run.prev.selectbug.log`.

### 4.1 After the select fix (5.2)

Same driver, bam-7 with the fix; outputs in `*/one_and_two_and_three.selectfix/`
and `*/run.selectfix.log`.

| | Step 2 | Step 3 | Sites added |
|---|---|---|---|
| `EC_163` | 15 | 15 | `gcry_ec.c:113` (the 1.6.3 branch), `:122` (non-secure path, 5.4) |
| `EC_182` | 14 | 14 | `gcry_ec.c:159` (non-secure path, 5.4) |
| `EC_182_noclamp` | 14 | 14 | `gcry_ec.c:159` |

The 1.6.3 leak is now reported. The masked swap (`gcry_ec.c:151`) is still
not, because the tested bit only reaches data there. The 13 false alarms
from 5.1 remain, so `EC_182` is still not proved.

### 4.2 After the public-memory candidates (5.1)

Select fix plus `CT_PUBMEM_INV=1` (section 5.1, "Fix"); outputs in
`*/one_and_two_and_three/` and `*/run.log`.

| | Step 2 | Step 3 | Rounds (step 2 / 3) | Time |
|---|---|---|---|---|
| `EC_163` | 4 | **4** | 1 / 1 | 17 s |
| `EC_182` | 3 | **3** | 5 / 4 | 29 s |
| `EC_182_noclamp` | 3 | **3** | 5 / 4 | 29 s |

Sites left after step 3:

| Site | `EC_163` | `EC_182` | `EC_182_noclamp` | Cause |
|---|---|---|---|---|
| `gcry_ec.c:113`, 1.6.3 branch | yes | | | real leak |
| `gcry_ec.c:122` / `:159`, non-secure path | yes | yes | yes | 5.4 |
| `gcry_mpi.c:43:5`, normalize loop condition | yes | yes | yes | 5.3 (real in noclamp) |
| `gcry_mpi.c:60:6`, `if (alimb)` | yes | yes | yes | 5.3 (real in noclamp) |

Gone from all three cases: 140/102 (`flags`), 58 (`nlimbs`), 81
(`limbno >= nlimbs`), 43:22, and the secure and non-secure loop conditions
(147/109, 156/119): 11 of the 13 stock failing asserts, all caused by 5.1. The
loop at 147 depends on `nbits` and so on 60. It is not reported separately,
because Boogie checks each assert under the assumption that the earlier ones
hold.

What is left in `EC_182` is two harness/encoding artifacts (5.3, 5.4). The
one real difference between the three programs, the 1.6.3 branch, now
separates `EC_163` from the other two. `EC_182` and `EC_182_noclamp` still get
the same report, because the clamp only binds copy 1 (5.3).

Candidates (30 per case, 13 public cells, 7 loop heads):

| | Kept | Dropped |
|---|---|---|
| `EC_163` | 30 | 0 |
| `EC_182`, `EC_182_noclamp` | 15 | 15: `result->{x,y,z}.alloced` at the 5 loops that write limbs (`ec_dup_point`, `ec_add_points`, `_gcry_mpi_swap_cond`, both main loops) |

The dropped ones are the "not maintained" case. `_gcry_mpi_swap_cond` writes
masked secret limbs through `a->d[i]`, and nothing bounds `i` from below, so
Boogie cannot exclude that a write lands on `a->alloced` (16 bytes before
`d[0]`). The same loops in `EC_163` only copy values that step 2 sees as
public, so there the candidate survives even if the write could alias.

Checks: an `assert false` at the end of the entry point, and one in the
`ec_dup_point` loop body, fail in the step-2 and final step-3 programs of all
three cases, so the new assumptions do not make the programs vacuous. In
step 3 exactly the 15 candidates proved in step 2 are assumed; the 15
dropped ones are checked again and fail again.

## 5. Causes

### 5.1 Loop havoc of public memory (steps 2 and 3)

Boogie checks a loop by forgetting every variable the loop writes and keeping
only the loop invariants. SMACK puts the whole `scalar` struct in one map,
`$M.0`. The normalize loop (`gcry_mpi.c:43`) writes `a->nlimbs`, so after it
`$M.0` and its second copy (`$M.0.dup` in step 2, `$M.0.shadow` in step 3)
are arbitrary. CT-Prover's candidate invariants only state that loop
condition variables are equal in both copies (e.g. `$i14 == $i14.shadow`);
none says that the public header fields stay equal. The fact that `flags`
and `nlimbs` are equal in both runs is lost, and every later check that reads
them fails: 140, 58, 81, and the loops whose bound comes from `nbits`.

This makes CT-Prover unable to prove `EC_182`, which is constant-time in the
model. It is a completeness problem, not a soundness one: forgetting values
only adds behaviors. Step 1 has no such problem, which is why benchmarks
proved by taint alone are not affected.

**Fix (applied, opt-in).** `script/vfct_analysis/public_mem_inv.py` adds
candidates of the form "this public memory cell holds the same value in
both runs". The driver runs it on the step-2 and step-3 inputs when
`CT_PUBMEM_INV=1`. Without the variable nothing changes.

- Cells come from the harness: every `public_in` requires of the entry point
  (`$load.iN, $M.k, ADDR, SIZE[, BYTES]`) gives one cell, or one per element.
- Each cell gets a ghost constant, `const $pubcell.n: ref`, bound by
  `requires ($pubcell.n == ADDR)` on the entry point. Callees such as
  `_gcry_mpi_normalize` cannot name the entry point's `$p1`, but they can
  name a constant. Both copies use the same address, because the entry point
  requires `$p1 == $p1.shadow`.
- At each loop head of a procedure whose `modifies` contains `$M.k`, one
  candidate per cell in `$M.k`:
  `assert {:pubmem_invariant} ($load.i1($M.k.dup, $pubcell.n) == 0)` in
  step 2 and
  `assert {:pubmem_invariant} ($load.i32($M.k, $pubcell.n) == $load.i32($M.k.shadow, $pubcell.n))`
  in step 3.
- The same lines go at the same places in both files, so step 3 still finds
  step 2's failures by line number.
- Wrong candidates are dropped by the existing round loop (`SecondAnalysis.py`),
  like bam's own.
- bam-991 `process_mark` turns a candidate proved in step 2 into
  `assume (...)`, the memory form of its `x := x.shadow` for proved scalar
  candidates. A candidate dropped in step 2 stays an assert and is checked
  again in step 3. Before this patch `process_mark` crashed on any assert
  whose left side is not a variable.

The method is generic: the harness of every benchmark has `public_in`
annotations. Whether a candidate survives depends on the code. It fails when
the cell is not public at entry (BearSSL's `x[0]`, see
`round_reduction/README.md` 6a) or when a loop writes through an index that
Boogie cannot bound (4.2). It does not restore one-run facts about secrets,
such as the clamp (5.3).

### 5.2 Select rule in the step-2 product (bam-7)

`_gcry_mpi_test_bit` returns `(limb & (1 << bitno)) ? 1 : 0`, a `select` in
the IR. bam-7 builds the dup (the "may differ" bit) of an assignment by
renaming every variable `x` to `x.dup` and replacing every literal with 0
(`dup_copyitem` in `bam/bam-7/lib/bpl/transformation/shadowing.rb`). For

```
$i15 := (if ($i14 == 1) then 1 else 0);
```

this yields (`EC_163/one_and_two_and_three/mul-bool-0.bpl`)

```
$i15.dup := (if ($i14.dup == 0) then 0 else 0);
```

which is always 0: the result of a select on a secret condition is treated
as public. The assert at `gcry_ec.c:113` (`$i17.dup == 0`, with `$i17.dup`
derived from this return value) therefore passes in step 2, and step 3 no
longer checks it: `mul-shadow-1.bpl` replaces the branch with
`$i17 := $i17.shadow`.

This is a soundness bug. The 1.6.3 leak is dropped, and `EC_163` is reported
only because of the false alarms from 5.1. Any secret-conditioned `select`
(the usual output of a C ternary, and common in constant-time helpers) can
hide a leak the same way. A sound rule is

```
$i15.dup := $or.i1($i14.dup, (if ($i14 == 1) then a.dup else b.dup));
```

where `a` and `b` are the two operands (here the literals, so both dups are 0).

**Fix (applied).** `ite_dup_copy` in bam-7's `shadowing.rb` emits this rule
for every assignment whose right side is an `if` expression. The condition
dup is the `$or.i1` of the dups of the variables in the condition. It is one
statement, so the bool product keeps its line count and the line alignment
that step 3 relies on. On `EC_163` the new product differs from the old one
in exactly that line:

```
$i15.dup := $or.i1($i14.dup,(if ($i14 == 1) then 0 else 0));
```

Only bam-7 (the step-2 product used by `vfct_find_bug.py`) is changed. The
step-3 product is not affected, because it copies the whole statement.

**Other benchmarks.** All 108 cases in `bech/` were scanned for `select`
instructions in their IR, using the step-1 output (`*-t.ll`) to check taint.
The 15 cases with no step-1 output have no `select` at all.

| | Count |
|---|---|
| `select` instructions | 85, in 28 cases (mostly Mbed TLS) |
| on a tainted condition | 2: `_gcry_mpi_test_bit` (this benchmark) and libsodium Poly1305 `poly1305_blocks` |
| in the 15 Table 3 cases | 15 (Mbed TLS RSA 11, DES 4), all on public conditions; BearSSL and Tongsuo have none |

The cases are compiled at `-O0`, where clang turns most ternaries into
branches and keeps a `select` only for simple ones such as `c ? 1 : 0`. So
secret `select`s are rare in this dataset.

The Poly1305 one is `hibit = st->final ? 0 : (1UL << 24)`. The result only
enters limb arithmetic, never a branch or an address. Its step-2 product
with and without the fix differs in that one line, and Boogie reports the
same failing assert in both. So no existing benchmark result changes. The
bug would matter for code that branches on, or indexes with, a value
computed by a secret ternary, as here.

### 5.3 Harness `assume` binds only the first copy

C `assume(e)` compiles to a branch to `__VERIFIER_assume(0)`. In the product
the branch is taken on copy 1's values, so a precondition on a secret (the
clamp on `scalar->d[0]`) holds for copy 1 only. Copy 2's scalar can be 0 or
short, and the bit-length sites (43, 60, the main loop bound) can fail in the
clamped cases too. For `public_in` fields this does not matter, because the
two copies are equal anyway.

### 5.4 Uninterpreted `flags & 1`

`mpi_is_secure` tests `flags & GCRYMPI_FLAG_SECURE`, which SMACK encodes
with the uninterpreted `$and.i32`. Even under `assume(flags == 1)` the solver
may take the non-secure path, so its sites (156, 159 / 119, 122) are reachable
in the model. This is why those lines appear at all.

### Diagnostic check (not CT-Prover's method)

To separate 5.1 from the rest, the step-2 product and the full step-3
product (`mul-tmp.bpl`) were checked once with Boogie `/loopUnroll:40`, the
clamp added as a `requires` on both copies. With loop havoc gone:

| Case | Step 2 fails | Step 3 fails |
|---|---|---|
| `EC_163` | 43, 60 | **113** (3), 122 (9) |
| `EC_182` | 43, 60 | 159 (6) |
| `EC_182_noclamp` | 43, 60 | 159 (6), 43, 60 |

Step 3 then matches the predictions except for the non-secure path (5.4).
Step 2 (before the fix) still misses 113 (5.2); 113 shows up here only because the full
shadow product checks every site.

## 6. Effect on witness detection

- Each of the 13 stock failures has a Boogie counterexample, but after the
  havoc in 5.1 that counterexample can hold two memory states no real run
  produces, such as different `flags`. Replaying it on the program shows no
  difference. In `EC_163` and `EC_182` no stock site has a witness at all.
  With the candidates (4.2), the sites left are 113 (real), the 5.4 artifact,
  and 43/60, which are real only without the clamp.
- Before the fix, a witness search started from CT-Prover's report could
  not find the 1.6.3 leak, because 113 was not in the report (5.2). With the
  fix it is. Seeding the search from the step-1 taint sites instead of the
  final report also avoids this kind of loss.
- Expected outcome of a working witness phase on this benchmark: `EC_163`
  1 confirmed site (113, once it is a candidate), `EC_182` 0,
  `EC_182_noclamp` the bit-length sites 43 and 60 (the loop at 147 also
  differs, but a witness diverges at 43 first).

## 7. Fixes

5.1 and 5.2 are applied. 5.3 and 5.4 are not.

| Cause | Fix |
|---|---|
| 5.1 | **Applied (opt-in, `CT_PUBMEM_INV=1`):** candidate loop invariants that public memory cells stay equal across copies, see 5.1. Removes 11 of the 13 stock failing asserts (4.2). |
| 5.2 | **Applied:** new `IfExpression` rule in bam-7 `dup_copy`, see 5.2. |

The 5.1 candidates alone do not prove `EC_182`. The same havoc also loses
the clamp fact `d[0] >= 0x40000000`, which is about one run, not an equality
between runs. So 43 and 60 stay. Proving `EC_182` would also need 5.3 (the
clamp in both copies) and a candidate kind that carries one-run facts or
frame facts ("this cell is not changed by the loop"). Neither exists in
CT-Prover.
| 5.3 | Compute the clamp in the harness, e.g. `d[0] = 0x40000000 + d[0] % 0x40000000` (`$urem` is interpreted), so both copies run it. |
| 5.4 | Test `flags == 1` in the harness wrapper instead of relying on the `&`, or add an axiom for `$and.i32(1, 1)`. |

## 8. Run

Environment as in `SINGLE_CASE.md` section 1. The driver treats every `*.c`
in the folder as a case and reads `../config.json`.

```bash
cd $CT_ROOT/bech/libgcrypt/EC_182          # or EC_163, EC_182_noclamp
./compile.sh                               # optional: mul.ll is already built
python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py 2>&1 | tee run.log
# with the public-memory candidates (4.2):
CT_PUBMEM_INV=1 python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py 2>&1 | tee run.log
```

Or use the selective-inline pipeline the same way. Each run recreates
`one_and_two_and_three/`. Map failing asserts to C lines by walking back from
the line in the last `mul-shadowN.txt` to the nearest `{:sourceloc}` in
`mul-shadow-N.bpl`. With `CT_PUBMEM_INV=1`, `mul-pubmem.txt` lists the cells
and candidates, and `*.nopubinv.bpl` are the inputs without them.

These folders are run outputs and are not committed (`.gitignore`); rerun the
driver to recreate them. The stock and select-fix runs need the tools as they
were before the fixes.

| Folder (per case) | Run |
|---|---|
| `one_and_two_and_three.prev.selectbug/` | stock (section 4) |
| `one_and_two_and_three.selectfix/` | select fix (4.1) |
| `one_and_two_and_three/` | select fix + public-memory candidates (4.2) |
