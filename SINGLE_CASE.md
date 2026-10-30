# Running a single Table 3 case: P4_3 (Tongsuo AES `decrypt`)

Manual steps to run only P4_3 with the authors' driver
`script/vfct_analysis/vfct_find_bug.py`, study the output of each step, and map
the final alarms back to the C source.

Counts quoted below come from the 2026-09-13 reference run (outputs in
`bech/Tongsuo/AES/one_and_two_and_three/`); a new run may differ slightly.
See also `TABLE3_REPRODUCTION.md` and `TABLE3_RESULTS.md`.

## 0. Two things to know before you start

- **Don't run the driver in** `bech/Tongsuo/AES` **itself.** It picks up every `*.c` file in the folder, so it would run both `decrypt` (P4_3) and `encrypt` (P4_4). Its `mkdir()` also runs `rm -rf one_and_two_and_three`, which would delete the reference-run outputs.
- **Use a sibling folder instead.** It's the simplest safe option because the driver reads `../config.json`, and the debug paths in the `.ll` file are `../Tongsuo/crypto/aes/aes_core.c`. Both still resolve from a sibling of `AES`.



## 1. Environment (same as `reproduce/run_table3.py`)

```bash
source ~/miniforge3/etc/profile.d/conda.sh
conda activate ctprover
export CT_ROOT=/home/ac7240/Documents/assignments/CT_Prover
export CT_SKIP_BUILDBECH=1               
export PATH="$CT_ROOT/script/vfct_analysis:$CT_ROOT/script:$CT_ROOT/smack/bin:$CT_ROOT/smack/build:$CT_ROOT/phasar/build/tools/phasar-llvm:$CT_ROOT/reproduce/bin:$CONDA_PREFIX/bin:$PATH"
export LD_LIBRARY_PATH="$HOME/miniforge3/envs/ctprover13/lib:$CONDA_PREFIX/lib"
export DOTNET_ROOT=$CONDA_PREFIX/lib/dotnet DOTNET_ROLL_FORWARD=LatestMajor DOTNET_MULTILEVEL_LOOKUP=0
which boogie smack svf-ex phasar-llvm SecondAnalysis.py geterror_pos_of_boogie_report.py
# the last two must resolve to script/vfct_analysis/, not script/
```



## 2. Set up a P4_3-only folder and run the driver

```bash
mkdir $CT_ROOT/bech/Tongsuo/AES_P4_3
cd    $CT_ROOT/bech/Tongsuo/AES_P4_3
cp ../AES/decrypt.c ../AES/decrypt.ll ../AES/decrypt.json .
python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py 2>&1 | tee run.log   # about 1 minute
cd one_and_two_and_three
```

The driver prints each command before running it. Use `run.log` to follow the steps below in order.

## 3. What each step does and what to inspect



### Step 1: taint analysis


| Printed command                                                                                             | Output                                          | What to look at            |
| ----------------------------------------------------------------------------------------------------------- | ----------------------------------------------- | -------------------------- |
| `svf-ex decrypt.ll`                                                                                         | `decrypt-k.ll`                                  | Preprocessed IR for Phasar |
| `phasar-llvm -m decrypt-k.ll -D ifds-taint --entry-points decrypt_wrapper_t --analysis-config decrypt.json` | `decrypt-taintres.txt` (stdout), `decrypt-t.ll` | See below                  |


- **Taint source:** `decrypt.json` marks parameter index 2 of `AES_decrypt` as the source. That's `key`, so the `rd_key` contents are secret.
- **Report:** `decrypt-taintres.txt` lists each tainted instruction, then `all taint position!`, then a count. That count is **x** (49 in the reference run).
- **Annotated IR:** `decrypt-t.ll` is the same IR with `!Tainted` / `!PointTainted` metadata added.
- **Early exit:** if the count were 0, the driver would stop here and report the case as constant-time.



### Step 2 setup: build the Boogie programs


| Printed command                                                                                                    | Output               |
| ------------------------------------------------------------------------------------------------------------------ | -------------------- |
| `smack -t ... --entry-points decrypt_wrapper --unroll 1 --loop-limit 1 -bpl decrypt.bpl decrypt-t.ll`              | `decrypt.bpl`        |
| `ruby -I bam-7/lib ... --shadowing decrypt.bpl -o decrypt-bool-0.bpl` (accepts taint, bool product, split asserts) | `decrypt-bool-0.bpl` |
| `ruby -I bam-5/lib ... --shadowing decrypt.bpl -o decrypt-tmp.bpl` (accepts taint, shadow product)                 | `decrypt-tmp.bpl`    |


Compare the assert forms at the same line number in the two files:

- Bool file: `assert ($nondet ==> ($p.dup == 0))`
- Shadow file: `assert ($nondet ==> ($p == $p.shadow))`

The two files must be line-aligned. That's what the bam-5 patch fixes.

### Step 2: bool verification loop (`findbuginboogie.runtillnoerrloopinv("bool")`)

1. `boogie /doModSetAnalysis /errorLimit 0 /timeLimit 3600 decrypt-bool-0.bpl` writes `decrypt-bool-0.txt`.
  - Reference run: 8 "loop invariant might not hold" errors and 40 "assertion might not hold" errors.
  - Check with `grep -c "loop invariant might not" decrypt-bool-0.txt` and `grep -c "assertion might not" decrypt-bool-0.txt`.
2. Because an invariant failed, `SecondAnalysis.py decrypt-bool-0.txt decrypt-bool-0.bpl decrypt-bool-1.bpl` comments out the failing `{:shadow_invariant}` lines. Run `diff decrypt-bool-0.bpl decrypt-bool-1.bpl` to see them.
3. Boogie runs again and writes `decrypt-bool1.txt`. The name has no dash; that inconsistency comes from the script. Reference run: 0 invariant errors and 56 assertion errors, so the loop stops.
4. `geterror_pos_of_boogie_report.py decrypt-bool1.txt` writes the `.bpl` line numbers of the failing asserts to `errorline.txt`.
  - The distinct C lines behind them are **y** (see section 5 for how to count).
  - Time: `a = 1 + product1` in `one_and_two_and_three_detail.csv`.



### Step 2 to 3 transfer (`trans_bool_to_shadow`)

1. Every line number in `errorline.txt`, plus the failed invariant lines, gets `assume {:VFCTMarked} true;` inserted before the same line of `decrypt-tmp.bpl`. The result is `decrypt-tmp-2.bpl`.
2. `bam-991 --process_mark decrypt-tmp-2.bpl -o decrypt-shadow-0.bpl` keeps only the marked asserts. Every unmarked assert becomes `x := x.shadow`; for example, `grep -n ':= .*\.shadow;$' decrypt-shadow-0.bpl` shows lines like `$p121 := $p121.shadow`.
3. Check the alignment:
  ```bash
   python3 $CT_ROOT/reproduce/check_mark_alignment.py . decrypt
  ```
   Every mark should land on an assert, and `first_div` should be `-`.



### Step 3: shadow verification loop

This is the same loop as step 2, run on `decrypt-shadow-0.bpl`:

- `decrypt-shadow-0.txt`: 8 invariant errors and 40 assertion errors
- `SecondAnalysis.py` builds `decrypt-shadow-1.bpl`
- `decrypt-shadow1.txt`: 0 invariant errors and 56 assertion errors

`decrypt-shadow1.txt` is the final result. Its distinct C lines are **z** (see section 5), and `b = a + product2`. Per-round Boogie times are in `veriftime.txt`.

## 4. Map the output back to the C source

SMACK puts `assume {:sourceloc "file", line, col} true;` before each statement. BAM puts each assert after that marker, so the nearest `sourceloc` above a failing line is the C location.

**a) Final step-3 alarms (z):**

```bash
awk 'FNR==NR{L[FNR]=$0;next} /assertion might not/{match($0,/bpl\(([0-9]+),/,m);k=m[1];
     while(k>0 && L[k]!~/sourceloc/)k--; match(L[k],/sourceloc "([^"]+)", ([0-9]+)/,s); print s[1]":"s[2]}' \
    decrypt-shadow-1.bpl decrypt-shadow1.txt | sort -t: -k2n | uniq -c
```

Use `decrypt-bool-1.bpl` and `decrypt-bool1.txt` to get y the same way. `python3 $CT_ROOT/reproduce/derive_table3.py` does the same calculation for the whole table.

**b) Step-1 taint positions (x):**

```bash
awk '/^![0-9]+ = !DILocation/{match($0,/^!([0-9]+) = !DILocation\(line: ([0-9]+)/,m);D[m[1]]=m[2];next}
     /!Tainted/&&/!dbg/{match($0,/!dbg !([0-9]+)/,m);print D[m[1]]}' decrypt-t.ll decrypt-t.ll | sort -n | uniq
```

**c) Look at one alarm in the Boogie file.** Pick a line N from `decrypt-shadow1.txt` and run `sed -n 'N-12,Np' decrypt-shadow-1.bpl`. For source line 1723, the reference run showed this:

```
assume {:sourceloc ".../aes_core.c", 1723, 13} true;
$p127 := $add.ref($add.ref(Td0,...),$mul.ref($i126,4));   // &Td0[s0>>24]
assert ($nondet ==> ($p127 == $p127.shadow));             // address must not depend on the secret
$i128 := $load.i32($M.2,$p127);
```

**d) Open the C code:** `sed -n 1620,1810p $CT_ROOT/bech/Tongsuo/Tongsuo/crypto/aes/aes_core.c`

- **Which code is compiled:** no `OPENSSL_AES_CONST_TIME`, `AES_ASM` or `FULL_UNROLL` flag is set. That selects the T-table `AES_decrypt` at line 1624, with the loop version at lines 1716–1777.
- **How the secret enters:** lines 1641–1644, `s0 = GETU32(in) ^ rk[0]` and so on.


| C lines (reference run)                    | Code                                                        | Meaning                                                                                                                                                                       |
| ------------------------------------------ | ----------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1723–1726, 1729–1732, 1735–1738, 1741–1744 | `Td0[(s0>>24)]`, `Td1[(s3>>16)&0xff]`, … computing `t0..t3` | **Actual non-CT case:** the table index depends on key-mixed state (cache-timing leak)                                                                                        |
| 1753–1756, 1759–1762, 1765–1768, 1771–1774 | Same lookups computing `s0..s3`                             | Same leak                                                                                                                                                                     |
| 1783–1786, 1790–1793, 1797–1800, 1804–1807 | `Td4[...]` in the last round                                | Same leak                                                                                                                                                                     |
| 1721 (8 asserts)                           | `for (;;)` loop head                                        | Loop state `s*/t*` holds secret data at loop entry. This is a loop-invariant check, not a memory access, which likely explains why you get 49 lines and the paper reports 48. |
| 1748 (taint only)                          | `if (--r == 0)`                                             | Flagged in step 1 but removed by step 2, because `decrypt_wrapper` declares `key->rounds` public                                                                              |
| 1727, 1733, …                              | `rk[4]`, `rk[5]`, …                                         | Not flagged: the `rk` pointer and offsets are public; only the values are secret                                                                                              |




## 5. Counting y and z

You count y and z the same way, from the **final round's Boogie report** of each step. `errorline.txt` won't work for this, for two reasons:

- **It gets overwritten.** It's rewritten after step 3, and after every `SecondAnalysis.py` round, so step 2's list is already gone when the run finishes.
- **It holds the wrong unit.** It lists `.bpl` line numbers, and several asserts can come from the same C line.



### Three levels of counting


| Level                                                     | Step 2 (bool) | Step 3 (shadow) |
| --------------------------------------------------------- | ------------- | --------------- |
| Boogie errors ("This assertion might not hold")           | 56            | 56              |
| Distinct `.bpl` lines                                     | 56            | 56              |
| **Distinct C** `file:line`, which is what Table 3 reports | **y = 49**    | **z = 49**      |


These counts come from the reference output in `bech/Tongsuo/AES/one_and_two_and_three`. The paper reports 48 for both. The gap from 56 to 49 is **aes_core.c:1721**, the `for (;;)` loop head, which has 8 failing asserts but counts once.

### How the mapping works

1. **Final round:** the last report with no loop-invariant errors. For P4_3 that's `decrypt-bool1.txt` (step 2) and `decrypt-shadow1.txt` (step 3).
2. **Failing lines:** each error line looks like `decrypt-bool-1.bpl(3050,3): Error: This assertion might not hold.`, so take the number N.
3. **Source location:** in the matching `.bpl`, walk upward from line N to the nearest `assume {:sourceloc "file", line, col} true;` and keep `file:line`.
4. **Count** the distinct `file:line` values.

You can use either `-0.bpl` or `-1.bpl` for step 3, since `SecondAnalysis.py` only comments lines out and the numbering stays the same.

### Commands

Run these from the output folder (`bech/Tongsuo/AES_P4_3/one_and_two_and_three`, or the reference folder `bech/Tongsuo/AES/one_and_two_and_three`):

```bash
# helper: print the distinct C file:line for each failing assert in <report> using <bpl>
srclines() {
  awk 'FNR==NR { L[FNR]=$0; next }
       /assertion might not/ {
         match($0, /bpl\(([0-9]+),/, m); k = m[1]
         while (k > 0 && L[k] !~ /sourceloc/ && L[k] !~ /^procedure/) k--
         match(L[k], /sourceloc "([^"]+)", ([0-9]+)/, s)
         print s[1] ":" s[2]
       }' "$1" "$2" | sort -u
}

# 1. confirm these are the final rounds (both must print 0)
grep -c "loop invariant might not" decrypt-bool1.txt decrypt-shadow1.txt

# 2. raw counts (optional)
grep -c "assertion might not" decrypt-bool1.txt decrypt-shadow1.txt

# 3. y and z
echo "y = $(srclines decrypt-bool-1.bpl   decrypt-bool1.txt   | wc -l)"
echo "z = $(srclines decrypt-shadow-1.bpl decrypt-shadow1.txt | wc -l)"

# 4. inspect the actual lines, and compare the two steps
srclines decrypt-bool-1.bpl   decrypt-bool1.txt   > y_lines.txt
srclines decrypt-shadow-1.bpl decrypt-shadow1.txt > z_lines.txt
diff y_lines.txt z_lines.txt      # empty for P4_3, so step 3 removed no C line
```

Two things to adjust for other cases:

- **More rounds:** if a case needs more rounds, use the highest-numbered files, such as `-bool2.txt` with `-bool-2.bpl`. The final round is the first report whose loop-invariant count (command 1) is 0.
- **x for comparison:** `tail -1 decrypt-taintres.txt` prints the number after `all taint position!`.



### Using the repo script instead

`reproduce/derive_table3.py` does exactly this (see `src_locations()` and `rounds()`). It only reads the fixed benchmark folders, though, `bech/Tongsuo/AES` for P4_3, so it won't find your `AES_P4_3` copy:

```bash
python3 $CT_ROOT/reproduce/derive_table3.py $CT_ROOT/bech $CT_ROOT/reproduce/runlogs/table3-fixed
```

For your single-case run, use the `srclines` commands above.

## 6. Clean up

```bash
rm -rf $CT_ROOT/bech/Tongsuo/AES_P4_3
```

The folder is untracked and doesn't affect the reference outputs.