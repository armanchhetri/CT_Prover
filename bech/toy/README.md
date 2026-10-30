# Toy benchmark: two RSA-style timing leaks

A small, hand-checkable program laid out like the other Table 3 benchmarks.
It exercises every stage of `vfct_find_bug.py` (`one_and_two_and_three`), and
each step removes or keeps something you can trace back to a C line.

Expected values below come from a validation run on 2026-09-14 with the tools
in this repo. They should match exactly if the toolchain is unchanged.

## 1. What the toy models

| C site | Modeled on | Step 1 (Phasar) | Step 2 (bool, bam-7) | Step 3 (shadow, bam-5) |
|---|---|---|---|---|
| `toy_priv.c:15` `if (x[0] == 0)` | public input check | not tainted | no check | no check |
| `toy_priv.c:20` `if (plen > TOY_PLEN)` | public length check | tainted: `sk` is the source | **proved** (`public_in(sk->plen)`) | — |
| `toy_priv.c:25` `plen > 0` (col 18) | same loop, public half | tainted | **proved** | — |
| `toy_priv.c:25` `*p == 0` (col 2) | BearSSL `rsa_i15_priv.c:51`, P6_5 | tainted | fails | **fails: leak** |
| `toy_modpow.c:20` `if (state == 0)` | Mbed TLS `bignum.c:1790`, P5_1 | tainted (`d` passed as `e`) | fails | **fails: leak** |
| `toy_modpow.c:24` `if (ei != 0)` | Mbed TLS `bignum.c:1846`, P5_1 | tainted | fails | **fails: leak** |
| `toy_modpow.c:16` back edge of `for` | loop state `state` depends on the secret | not a taint site (BAM adds it) | fails | fails |
| `toy_priv.c:37` `x[blind]`, `blind = d - d` | constant that only looks secret | tainted | fails (bool over-approximation) | **proved** |

What each leak reveals:
- **Line 25:** how many leading zero bytes the secret prime has, the P6_5 case study in the paper (Fig. 9).
- **Lines 20 and 24:** the position of the exponent's top set bit and every exponent bit, via square-and-multiply.

Call chain, so the analysis is interprocedural: `decrypt_wrapper` → `toy_rsa_private` → `toy_modpow` → `toy_mulmod`.

## 2. Input files

| File | Role |
|---|---|
| `config.json` | Read by the driver as `../config.json`: UNROLL, LOOPLIMIT, timelimit, errorlimit |
| `src/toy.h` | `toy_key`: `plen`, `n` public; `p[4]`, `d` secret |
| `src/toy_priv.c` | `toy_rsa_private`: `assert`, public check, leading-zero loop, `d - d` site |
| `src/toy_modpow.c` | `toy_mulmod`, `toy_modpow` (square-and-multiply with a leading-zero skip) |
| `RSA/decrypt.c` | Two harnesses: `decrypt_wrapper` (SMACK/BAM entry, `public_in` annotations) and `decrypt_wrapper_t` (Phasar entry) |
| `RSA/decrypt.json` | Phasar taint source: `toy_rsa_private` parameter 1 (`sk`) |
| `RSA/compile.sh` | clang-12 `-O0 -g`, llvm-link, `opt -mem2reg`, producing `decrypt.ll` |
| `RSA/decrypt.ll` | Shipped linked IR; the driver skips `compile.sh` by default |

`compile.sh` is the authors' script with one change: the SMACK include path is `../../../smack/share/smack/include` instead of `/home/luwei/...`.

## 3. Run

Use the environment block from `SINGLE_CASE.md` section 1, then:

```bash
cd $CT_ROOT/bech/toy/RSA
./compile.sh                    # optional: rebuilds decrypt.ll (needs reproduce/bin on PATH)
python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py 2>&1 | tee run.log   # about 15 s
cd one_and_two_and_three
```

Each run deletes and recreates `one_and_two_and_three/`.

Helper used below. It prints `INV|ASSERT bpl-line C-file:line:col` for every failure in a report:

```bash
srclines() {   # srclines <program.bpl> <report.txt>
  awk 'FNR==NR{L[FNR]=$0;next} /might not/{match($0,/bpl\(([0-9]+),/,m);k=m[1];
       while(k>0 && L[k]!~/sourceloc/ && L[k]!~/^procedure/)k--;
       match(L[k],/sourceloc "([^"]+)", ([0-9]+), ([0-9]+)/,s);
       print (($0~/invariant/)?"INV":"ASSERT"), m[1], s[1]":"s[2]":"s[3]}' "$1" "$2"
}
```

## 4. File-by-file walkthrough

The driver prints each command before running it (see `run.log`). Files are listed in the order they're created.

### `decrypt.ll` (copied in from `RSA/`)

- **Check:** `grep -n "^define\|^declare" decrypt.ll`
- **Expect:** 5 definitions (`decrypt_wrapper`, `decrypt_wrapper_t`, `toy_mulmod`, `toy_modpow`, `toy_rsa_private`) and external declarations `getx`, `getkey`, `public_in`, `__SMACK_value(s)`, `__assert_fail`.
- **Note:** `-mem2reg` has already turned locals into SSA values and phi nodes, e.g. `%.01 = phi i32 [0, ...], [%9, ...]` for `state`.

### `decrypt-k.ll` (`svf-ex decrypt.ll`)

- **What it is:** SVF's module preprocessing, written out as `<stem>-k.ll`.
- **Check:** `diff decrypt.ll decrypt-k.ll`
- **Expect:** the three constant-expression `getelementptr` arguments of `__assert_fail` (from `assert(x && sk)`) become separate instructions `%8`, `%9`, `%10`. Everything after them in `toy_rsa_private` is renumbered by +3. No semantic change.

### `decrypt-taintres.txt` and `decrypt-t.ll` (Phasar IFDS taint analysis)

- **Report:** `decrypt-taintres.txt` lists 6 instructions marked `!Tainted`, then `all taint position!` and `6`. That count is **x**.
- **Annotated IR:** `decrypt-t.ll` is `decrypt-k.ll` plus metadata:

  | Metadata | Meaning | Count |
  |---|---|---|
  | `!Tainted` | observable site: branch condition or memory address depends on the secret | 6 |
  | `!ValueTainted` | value depends on the secret (not observable by itself) | 34 |
  | `!PointTainted` | pointer to secret memory | 7 |

- **Map to C:**
  ```bash
  awk '/^![0-9]+ = !DILocation/{match($0,/^!([0-9]+) = !DILocation\(line: ([0-9]+), column: ([0-9]+)/,m);D[m[1]]=m[2]":"m[3];next}
       /^define/{fn=$0} /!Tainted/&&/!dbg/{match(fn,/@[A-Za-z0-9_.]+/,f);match($0,/!dbg !([0-9]+)/,m);print f[0],D[m[1]]}' decrypt-t.ll decrypt-t.ll
  ```
- **Expect:** `toy_rsa_private` at 20:6, 25:18, 25:2, 37:13 and `toy_modpow` at 20:7, 24:7.
- **Line 15 isn't tainted:** `x` isn't a source. That's step 1 pruning.
- **How the taint crosses calls:** it starts at `sk`, flows through `sk->d` into `toy_modpow`'s parameter `e`, then to `ei` and `state`.

### `decrypt.bpl` (`smack -t ... --entry-points decrypt_wrapper`)

- **What it is:** a plain Boogie translation. `-t` carries the taint metadata into the output.
- **Procedures:** `decrypt_wrapper` is `{:entrypoint}`, and callees are `{:inline 1}`, so Boogie inlines them into the entry point. That's why error traces show `inline$toy_rsa_private$0$...`.
- **Markers:** `grep -n "{:Tainted}" -A1 decrypt.bpl` finds 8 markers. 6 match the Phasar sites. The other 2 repeat the marker on the `assume !(cond)` else-edge of the two conditional branches that SMACK splits.
- **Annotations:** `call public_in(...)` shows the harness annotations as SMACK emits them. BAM turns them into `requires`.

### `decrypt-bool-0.bpl` (bam-7: taint, bool product, split)

- **Shape:** every variable `v` gets `v.dup : i1` ("may differ between two runs"), and each operation ORs the `.dup` bits of its operands.
- **Preconditions:** `grep -n "requires" decrypt-bool-0.bpl` shows `$p0.dup == 0`, the two `x[]` bytes, `$p1.dup == 0`, and the `plen` and `n` fields `== 0`. These are the translated `public_in` calls.
- **Checks:** 15 `assert ($nondet ==> (v.dup == 0))` and 4 `{:shadow_invariant}`.

| C location | What is checked | Result in round 0 |
|---|---|---|
| priv 20:6 | `plen > 4` condition | pass |
| priv 25:2 (×2) | loop entry: `plen`, `p` | pass |
| priv 25:18 | `plen > 0` | pass |
| priv 25:2 | loop condition, value `*p == 0` | **fail** |
| priv 25:2 (×2) | back edge: `plen`, `p` | pass |
| priv 37:13 | address `x + blind` | **fail** |
| modpow 16:7 (×2) | loop entry: `state`, `k` | pass |
| modpow 20:7 | `state == 0` | **fail** |
| modpow 24:7 | `ei != 0` | **fail** |
| modpow 16:2 (×2) | back edge: `state` **fail**, `k` pass | |
| smack.c:1412 | `$malloc` size (never reached) | pass |
| invariants | `p`, `plen` (while loop); `k`, `state` (for loop) | `state` **fails** |

Why these checks exist:
- **Loop entry and back edge:** BAM adds them for every loop-carried variable that feeds a checked expression (`bam-7/lib/bpl/transformation/shadowing.rb:730-797`).
- **Why `p` and `plen` pass:** the bool product has no implicit flow. `p++` keeps `p.dup == 0` even though the loop runs a secret-dependent number of times. Only the branch itself is caught.

### `decrypt-tmp.bpl` (bam-5: taint, shadow product, split)

- **What it is:** the same program as `decrypt-bool-0.bpl`, but with `v.shadow` (a full second copy) instead of `v.dup`. Assertions read `v == v.shadow`.
- **Alignment:** it's built now but only used after step 2, and it must be line-aligned with the bool file:
  ```bash
  python3 $CT_ROOT/reproduce/check_mark_alignment.py . decrypt
  # expect: status ok, marks 6, on_assert 6, first_div None
  ```
  Checking this needs the step-2 reports, so run it at the end.

### Step 2 rounds

| File | Created by | Expect |
|---|---|---|
| `decrypt-bool-0.txt` | `boogie decrypt-bool-0.bpl` | 6 errors: INV modpow 16:7; ASSERT priv 25:2, 37:13; modpow 20:7, 24:7, 16:2 |
| `decrypt-bool-1.bpl` | `SecondAnalysis.py` | Same file with the failing invariant commented out: `//   assert {:shadow_invariant} ($i4.dup == 0);` (`state`) |
| `decrypt-bool1.txt` | `boogie decrypt-bool-1.bpl` | 5 errors, 0 invariant failures, so the loop stops |
| `errorline.txt` (temporary) | `geterror_pos_of_boogie_report.py decrypt-bool1.txt` | failing assert lines 1884, 1984, 2099, 2133, 2152 |

Run `srclines decrypt-bool-1.bpl decrypt-bool1.txt | cut -d' ' -f3 | cut -d: -f1,2 | sort -u`. It gives **y = 5** C lines: priv 25, 37; modpow 16, 20, 24.

### Transfer to step 3

- **`decrypt-tmp-2.bpl` (from `trans_bool_to_shadow`):**
  - **What:** `decrypt-tmp.bpl` with `assume {:VFCTMarked} true;` inserted before the 6 lines from step 2 (5 asserts plus the `state` invariant).
  - **Check:** `grep -n VFCTMarked -A1 decrypt-tmp-2.bpl`
- **`decrypt-shadow-0.bpl` (bam-991 `--process_mark`):**
  - **What:** marked checks are kept; every unmarked check becomes `v := v.shadow;`, re-synchronizing the copies at sites step 2 already proved.
  - **Check:** `grep -n 'assert (\$nondet\|assert {:shadow_inv\|^  \$[a-z0-9]* := \$[a-z0-9]*\.shadow;$' decrypt-shadow-0.bpl`
  - **Expect:** 5 marked asserts, 1 marked invariant (`$i4 == $i4.shadow`), 12 `:= .shadow` rewrites, and the untouched `$malloc` assert.

### Step 3 rounds

| File | Expect |
|---|---|
| `decrypt-shadow-0.txt` | 5 errors: INV modpow 16:7; ASSERT priv 25:2; modpow 20:7, 24:7, 16:2. **priv 37:13 is gone.** |
| `decrypt-shadow-1.bpl` | invariant on `state` commented out |
| `decrypt-shadow1.txt` | 4 errors, 0 invariant failures |
| `errorline.txt` (final) | 1885, 2100, 2134, 2153 |

Run `srclines decrypt-shadow-1.bpl decrypt-shadow1.txt`. It gives **z = 4** C lines: priv 25; modpow 16, 20, 24.

Why priv 37:13 is proved in step 3: `decrypt-shadow-0.bpl` computes `$i := $sub.i32(d, d)` and `$i.shadow := $sub.i32(d.shadow, d.shadow)`. Both are 0, and `x == x.shadow` comes from `public_in(x)`, so `x + 0 == x.shadow + 0`.

### Timing and summary files

| File | Contents |
|---|---|
| `one_and_two_and_three_detail.csv` | columns `1`, `product1`, `product2`: about 0.03 s, 7 s, 8 s; paper-style `a = 1 + product1`, `b = a + product2` |
| `veriftime.txt`, `vrtime-use.txt`, `decryptvf.txt` | per-round Boogie times |
| `one_and_two_and_three.csv` | total time |

## 5. Result

| | Instructions / asserts | Distinct C lines |
|---|---|---|
| x (step 1) | 6 | 5 (priv 20, 25, 37; modpow 20, 24) |
| y (step 2) | 5 | 5 (priv 25, 37; modpow 16, 20, 24) |
| z (step 3) | 4 | 4 (priv 25; modpow 16, 20, 24) |

The steps prune different sites, so y isn't a subset of x:
- **Step 2** removed priv 20 and the public half of priv 25.
- **Step 2 added** modpow 16, a BAM loop check that Phasar never tainted.
- **Step 3** removed priv 37.

## 6. Design notes

These are two things the first draft got wrong, both fixed:

- **Use `d - d`, not `d ^ d`.** SMACK's default integer encoding leaves bitwise operators (`$xor.i32`, `$and.i32`, shifts) uninterpreted. Boogie can't prove `xor(d,d) == xor(d',d')`, so step 3 couldn't remove the site. `$sub` is interpreted. This is a limitation of the method as implemented; see `LIMITATION_BITWISE_ENCODING.md` in the repo root.
- **A loop needs secret-dependent state carried by data flow for any invariant to fail.** A plain `if ((e >> k) & 1)` loop leaves every invariant valid, and `SecondAnalysis.py` never runs. `state |= ei`, as in Mbed TLS's leading-zero skip, makes the `state` invariant fail.
