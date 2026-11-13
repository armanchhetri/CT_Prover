# Witness generation for CT-Prover alarms: related approaches

Goal: after CT-Prover (with selective inlining) finishes on every benchmark,
classify each site it cannot prove, and for as many as possible produce a
**witness**: a concrete input to the wrapper, two values of the secret with the
same public part, whose runs differ at the site (branch outcome or address).

Question: can CT-Prover's taint-directed self-composition be used for that,
given that it over-approximates, and what do other tools do?

## 1. Short answer

- An over-approximating verifier cannot confirm a leak by itself. A failed
  check means "no proof found", and its counterexample may describe two runs
  that do not exist.
- It is still the right first stage. It proves most sites safe, points to the
  rest, and its counterexamples are good starting points.
- Confirmation needs an **under-approximating** analysis (every result it
  reports is real) or **concrete execution**. Almost every tool that reports
  confirmed leaks uses one of these.
- The product program (self-composition) is useful for both. ct-fuzz and
  DifFuzz run a product concretely to find witnesses. Binsec/Rel does
  relational symbolic execution, a bounded, exact version of the same product.
- So the sensible design is: CT-Prover decides which sites need work, an
  under-approximating search over the same product looks for a witness per
  site, and a concrete replay of the original wrapper decides "confirmed".

## 2. Where CT-Prover's pipeline loses precision

A Boogie counterexample is a real pair of runs only if the path to the site
passes none of these points. Each one comes from this repository's
experiments.

| Source | Effect on a counterexample | Seen in |
|---|---|---|
| Loop cut: variables and memory maps written in a loop are havocked at the head | the two copies can hold values no run produces | libgcrypt 5.1, P6_5 header word |
| Candidate invariants dropped by the round loop | less is known after every loop | `round_reduction/README.md` |
| Uninterpreted `$and`, `$xor`, `$shl`, `$lshr` (SMACK integer mode) | results of bit operations are arbitrary | libgcrypt 5.4, `LIMITATION_BITWISE_ENCODING.md` |
| Unbounded integers instead of machine integers | no wrap-around; models can use values that do not fit | SMACK encoding |
| Harness `assume` binds copy 1 only | copy 2 can violate a precondition | libgcrypt 5.3 |
| Summaries / de-inlined procedures with contracts | callee effects replaced by the contract | selective inlining, demand summaries |
| Step 1 taint and step 2 bool product are not about values | sites are kept because of data flow, not because values can differ | every case |

Boogie also checks each assert assuming the earlier asserts hold, so it
reports only the first divergence on a path. That is fine for witnesses: the
first divergence is the one a witness must show.

When the counterexample path crosses none of the rows above (for example, a
site before the first loop, with no bit operations on the secret), its input
values are a witness candidate that can be replayed directly. In crypto code
most sites sit after or inside a loop, so this will be the exception.

## 3. Approaches

### 3.1 Over-approximating static analysis (proof-oriented)

| Tool | Method | Output for a violation | Where it fails for witnesses |
|---|---|---|---|
| ct-verif (USENIX Sec 2016) | product program, Boogie | failing assert | same limits as CT-Prover; no witness |
| CT-Prover (FSE 2024) | taint, bool product, shadow product, Boogie | site list | section 2 |
| CacheAudit (USENIX Sec 2013) | abstract interpretation on x86, cache domains | bound in bits for the whole program | no sites, no inputs |
| CacheS (USENIX Sec 2019) | abstract interpretation with a secret-augmented symbolic domain, binaries | sites | sites only; the authors confirmed leaks against known reports and by hand |
| Blazer (PLDI 2017) | trace partitioning instead of self-composition, Java | proof, or an *attack specification* (which partition leaks) | the specification describes inputs, it is not a concrete pair |
| Themis (CCS 2017) | relational Hoare logic guided by taint, Java | violation reports | verification tool; reports need checking |

These tools can say "safe" but never "this input pair leaks". Their alarms
are the same kind of output CT-Prover gives.

### 3.2 Under-approximating relational analysis (bug-finding)

| Tool | Method | Witness? | Where it fails |
|---|---|---|---|
| Binsec/Rel (S&P 2020), Binsec/Rel2 | relational symbolic execution on binaries, pairs of paths explored together, shared parts kept syntactically equal | yes: a model gives both inputs; bounded verification when all paths up to the bound are explored | path explosion; loops only to a bound; needs a model of initial memory |
| Pitchfork (PLDI 2020) | symbolic execution (angr) for CT and Spectre | violating trace | scale, loop bounds |
| CaSym (S&P 2019) | symbolic execution on LLVM IR with cache models | yes, from the solver | loop handling, scale |
| CacheD (USENIX Sec 2017) | symbolic execution along one recorded trace | yes, for that path | only the recorded path |
| Abacus (ICSE 2021) | trace-based symbolic execution plus Monte Carlo counting of leaked bits per site | per-site leakage estimate | one path; CacheQL reports over-counting when sites depend on each other |
| InsecSL / Underflow (ICFEM 2023) | under-approximate relational logic, automated by symbolic execution | yes, by construction every finding is real | prototype; C subset |

The common idea: drop the soundness-for-proofs requirement, keep only real
paths, and let the solver return values. This is the direction the
"incorrectness logic" line of work (O'Hearn, POPL 2020) formalises: an
under-approximate triple guarantees every reported state is reachable.
InsecSL is the relational version for information leaks.

### 3.3 Dynamic analysis

| Tool | Method | Witness? | Where it fails |
|---|---|---|---|
| ctgrind (Langley 2010), TIMECOP (SUPERCOP) | mark the secret as undefined, Valgrind reports branches and addresses that use it | a concrete run that touches the secret, not a pair | data flow, not divergence; coverage |
| BoringSSL `CONSTTIME_SECRET`, Mbed TLS "constant-flow" tests | the same idea with Valgrind or MemorySanitizer, run in CI | as above | as above |
| DATA (USENIX Sec 2018) | record address traces for many inputs, compare, statistical tests | yes: inputs whose traces differ | coverage depends on the inputs tried |
| Microwalk (ACSAC 2018), Microwalk-CI (CCS 2022) | the same, with mutual information per site; CI integration | yes | coverage |
| dudect (DATE 2017) | black-box timing measurements, Welch t-test | statistical evidence only | no site, no exact input pair |

### 3.4 Fuzzing the product program

| Tool | Method | Witness? | Where it fails |
|---|---|---|---|
| ct-fuzz (ICST 2020) | builds the self-composed product of the program and runs it with AFL; a divergence in branch or address between the copies is a crash | yes: the crashing input is the pair; trace logs give the source line | fuzzing coverage; deep conditions (a particular limb being zero) are hard to hit |
| DifFuzz (ICSE 2019) | differential fuzzing of Java for resource-usage differences | yes | coverage; resource cost, not exact sites |

ct-fuzz is the closest existing work to the plan here: it uses ct-verif's
product idea, but executes it instead of proving it.

### 3.5 Evaluations and practice

- Geimer et al., CCS 2023, evaluated Binsec/Rel2, Abacus, ctgrind, dudect and
  Microwalk-CI on 25 cases from OpenSSL, Mbed TLS and BearSSL. Tools miss real
  vulnerabilities, for reasons including SIMD, implicit flows and secrets
  generated inside the code.
- Fourné et al., USENIX Sec 2024, a usability study of 6 CT tools: every tool
  had similar usability problems. Developers ask for clear output that maps to
  the violation, which a concrete witness is.
- In library CI, the tools actually used are the dynamic ones (Valgrind or
  MemorySanitizer constant-flow tests, TIMECOP, dudect-style tests). Formal
  tools are used mostly by research groups and for specific verified code.

## 4. Can the over-approximation be made precise enough?

Not in general. Each refinement (better invariants, interpreted bit
operations, both-copy preconditions) removes a class of spurious alarms, as
the libgcrypt runs show (13 to 3 failing asserts on `EC_182`). None of them
turns an alarm into a guarantee that a witness exists. Two things do:

1. **Under-approximation per site.** Remove the abstraction instead of
   refining it. For one site: inline everything on the path, unroll loops to a
   bound k, use bit-vector semantics, put preconditions on both copies, and ask
   the solver for a model. A model of that query is a real pair of runs of at
   most k iterations, up to the encoding. This is bounded model checking of
   the product, the same thing Binsec/Rel does on binaries. Unrolling is not
   allowed for proofs; here it is safe, because a bounded search only claims
   what it finds.
2. **Concrete replay.** Build the inputs from the model, run the compiled
   wrapper twice, and record the branch outcome or address at the site. If
   they differ, the leak is confirmed, whatever the encoding did. If they do
   not, the model relied on an encoding gap (bit operations, integer width),
   and that is recorded as the reason.

CT-Prover's counterexamples are useful as seeds for both: values of the
public part and of the secrets that the bounded search or a fuzzer can start
from.

## 5. Proposed classification

One label per site, plus a reason code.

| Label | Meaning | How it is decided |
|---|---|---|
| **Proved** | constant-time at this site | CT-Prover proof (not a candidate) |
| **Confirmed** | concrete input pair, same public part, replayed on the compiled wrapper, observations differ at the site | replay |
| **Model witness** | a bounded, exact search (no havoc, both-copy preconditions) found a pair, but replay does not show it yet | bounded product query; reason code says why replay failed (encoding, harness, tool) |
| **Unresolved** | no witness within the budget, no refutation | bounded search to depth k and fuzzing found nothing; record k and the budget |
| **Refuted** | the alarm is shown spurious | a stronger proof: more candidate invariants, full unrolling where the loop bound is a constant, or exhaustive check of a small input space. Reason code: `havoc`, `encoding`, `harness` |
| **Policy** | divergence exists, but only in a value the library treats as public | needs a declassification decision (BearSSL's `x[0]` bit length) |

Your "most likely" category is better split by evidence rather than by
judgement. "Model witness" is strong evidence. "Unresolved" sites can be
ranked by objective scores: estimated leaked bits (Abacus-style sampling on
the bounded query), or the search depth reached.

Applied to the libgcrypt benchmark (`bech/libgcrypt/README.md` 4.2):

| Site | `EC_163` | `EC_182` | `EC_182_noclamp` |
|---|---|---|---|
| `gcry_ec.c:113` | Confirmed (expected) | — | — |
| `gcry_ec.c:122` / `:159` | Refuted, `encoding` (`$and`) | same | same |
| `gcry_mpi.c:43:5`, `:60:6` | Refuted, `harness` (clamp on copy 1 only) | same | Confirmed (expected: scalar 0 vs nonzero) |

These labels are predictions; no witness has been generated yet.

## 6. Sources

- ct-fuzz: He, Emmi, Ciocarlie, ICST 2020, [arXiv 1904.07280](https://arxiv.org/abs/1904.07280v1)
- Binsec/Rel: Daniel, Bardin, Rezk, IEEE S&P 2020, [arXiv 1912.08788](https://doi.org/10.48550/arXiv.1912.08788)
- Blazer: Antonopoulos et al., PLDI 2017, [PDF](https://www.cs.yale.edu/homes/antonopoulos-timos/PLDI-2017.pdf)
- CacheS: Wang et al., USENIX Security 2019, [USENIX page](https://www.usenix.org/conference/usenixsecurity19/presentation/wang-shuai)
- Abacus: Bao et al., ICSE 2021, [PDF](https://faculty.ist.psu.edu/wu/papers/abacus.pdf); over-counting noted in CacheQL, [arXiv 2209.14952](https://arxiv.org/pdf/2209.14952)
- InsecSL: Murray, Yan, Ernst, ICFEM 2023, [arXiv 2107.05225](https://www.arxiv.org/abs/2107.05225)
- Geimer et al., CCS 2023, [HAL](https://hal.univ-lille.fr/hal-04474774v1)
- Fourné et al., USENIX Security 2024, [USENIX page](https://www.usenix.org/conference/usenixsecurity24/presentation/fourne)
- From memory, not re-checked: CacheAudit (Doychev et al., USENIX Sec 2013),
  CacheD (Wang et al., USENIX Sec 2017), CaSym (Brotzman et al., S&P 2019),
  Pitchfork (Cauligi et al., PLDI 2020), Themis (Chen, Feng, Dillig, CCS 2017),
  DATA (Weiser et al., USENIX Sec 2018), Microwalk (Wichelmann et al., ACSAC
  2018), Microwalk-CI (CCS 2022), dudect (Reparaz et al., DATE 2017),
  DifFuzz (Nilizadeh et al., ICSE 2019), ctgrind (Langley, 2010),
  Incorrectness Logic (O'Hearn, POPL 2020).
