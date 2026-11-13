# Side quest: later-use leaks and CT-Prover's leakage model

Question: does CT-Prover's leakage model cover leaks that appear when
secret-dependent data is used later, as in TLBleed? And what else is
missing from the model?

Sources in this folder: `tlbleed-usenixsec2018.pdf` (§9.3, Fig. 13),
`tlbleed-slides-usenixsec2018.pdf`, `tlbleed-slides-blackhat2018.pdf`,
`ct-verif-usenixsec2016.pdf` (Example 3, §5, §8), and `../fse24.pdf`
(Def. 2.1, Fig. 6, Lemma 4.1).

## The pattern

TLBleed attacks an old libgcrypt RSA exponentiation that was hardened
against Flush+Reload. The multiply always runs, and the result is used
only if the key bit is 1, by swapping the `rp` and `xp` pointers. The
slides call this "F+R hardened: conditional pointer swap". The leak shows
up later: the next iteration reads through `rp`, and which buffer (and
TLB set) that is depends on the bit.

```c
if (e_bit_is1) { tp = rp; rp = xp; xp = tp; }   // (A) secret branch
_gcry_mpih_sqr_n_basecase(xp, rp);             // (B) later read through rp
```

## Conclusion

CT-Prover covers this case. Every later use of this kind ends in a branch
or memory address that depends on the secret, and both are in the model.
Def. 2.1 observes only the array index, but the implementation compares
the full load/store address: `accesses` in
`bam/bam-5/lib/bpl/transformation/shadowing.rb` yields the address argument
of `$load`/`$store`.

- Branch-free swap (`select` or mask): the pointer is tainted, so the
  later load (B) is reported.
- Branchy swap: the branch (A) is reported. The taint rules (T-If) do not
  follow implicit flows, so (B) is not reported. The verdict is still
  correct.

Two points came out of the discussion. Neither is a research contribution
on its own.

### 1. Variable-time operations (excluded)

These are operations whose latency depends on their operands: integer
DIV/REM by operand size, floating-point operations on subnormals. A
recent example is KyberSlash. ct-verif already models them in theory
(Example 3: `x := e2 / e3` leaks `S(e2, e3)`) but does not implement them.
Adding the rule to CT-Prover would be easy.

We exclude it because LLVM IR is the wrong level for this question.
Whether an operation is variable-time is a property of the machine
instruction that runs it. Instruction selection decides that: a division
by a constant may become a multiply and shift, and a 64-bit division may
become a library call. ct-verif says so itself (§5): operand-based
constant-time "is generally not preserved" from LLVM to machine code.
Binary-level tools, such as Binsec/Rel and the dynamic tools in
`detection_vs_proving.md`, check the actual instructions and are the
right tools for this task.

### 2. Reporting the site the attacker observes (usability)

For the branchy swap, CT-Prover reports the branch (A), which is the root
cause. TLBleed measures the later reads (B). The branch could also be
linked to the later sites it affects:

- Step 1: add implicit-flow taint as a separate label ("depends on the
  branch at ℓ").
- Step 2: at the merge point, `b_x := b_x ∨ b_c` for each variable
  assigned under the branch.
- Step 3: turn small branches into straight-line code inside the product
  (each copy runs the body under its own condition), so the copies can
  differ in data and the address guard at (B) fails.

This is only a usability improvement. It changes no verdict: the program
is already rejected at (A), and Theorem 4.4 holds as is. It finds no new
leaks, proves nothing new, and uses standard techniques. Its value is a
more useful report that points at the code the attacker actually measures.

Side note: Lemma 4.1 ("untainted at ℓ ⇒ same value in both runs") is false
for (B), where `rp` is untainted but differs between the runs. It holds
only when no secret branch comes before ℓ. Theorem 4.4 is unaffected.

## Link to witness generation

CT-Prover's leftover sites are potential leaks. A site becomes confirmed
once there is a replayable witness: two inputs with the same public part
whose runs differ at the site (see `detection_vs_proving.md`).

Point 2 can be a small part of that work. A witness for branch (A) shows
that the condition differs between the two runs. Point 2 adds which later
sites differ because of it. For TLBleed, that means which addresses
differ, and so which cache lines, pages or TLB sets an attacker could
watch. So a full report could say:

> branch (A) depends on the secret; with these two inputs, the loads at
> (B) use different addresses.

Witness generation does the main work: building the input pair and
replaying it. Point 2 only explains what the witness shows an attacker.
