# Leak detection vs. constant-time proving: related work

Source: Cai, Song, Chen. *Towards Efficient Verification of Constant-Time
Cryptographic Implementations.* FSE 2024 (`../fse24.pdf`). Reference numbers
in brackets are from its bibliography. Section C lists tools the paper does
not cite.

The test used here:

- A **proving** tool (CT-Prover, ct-verif) reports the sites it could not
  rule out. These are potential leaks.
- A **detection** tool reports leaks backed by concrete inputs or runs. A leak
  is confirmed when there is a replayable witness: two inputs with the same
  public part whose runs differ in a branch condition or memory address at
  the site.

Binsec/Rel calls these two properties *sound* (every real leak is reported)
and *correct* (every report is a real leak). CT-Prover's "execution traces"
are Boogie counterexamples on the product program, not replayed runs, and
the paper confirms its leftover sites by hand (§5.2).

## A. Detection tools cited in the paper

### A1. Dynamic tools that run the program on concrete inputs

The paper (§6) says these are "often effective in bug-finding, but cannot
prove the absence of timing side-channel leakages".

| Ref | Tool | Citation | Method | Witness |
|---|---|---|---|---|
| [78] | DATA | Weiser, Zankl, Spreitzer, Miller, Mangard, Sigl. *DATA: Differential Address Trace Analysis: Finding Address-based Side-Channels in Binaries.* USENIX Security 2018 | Runs the binary with different secrets, compares address traces, statistical tests | Real executions that differ. Statistical, no single input pair per site |
| [51] | ct-fuzz | He, Emmi, Ciocarlie. *ct-fuzz: Fuzzing for Timing Leaks.* ICST 2020 | Self-composed product (as in ct-verif) driven by a fuzzer | A concrete input pair with the same public part and different observations |
| [83] | CacheQL | Yuan, Liu, Wang. *CacheQL: Quantifying and Localizing Cache Side-Channel Vulnerabilities in Production Software.* USENIX Security 2023 | Learns from traces how much each site leaks, localizes sites | Real traces plus a leakage amount. No pair per site |
| [70] | CANAL | Sung, Paulsen, Wang. *CANAL: A Cache Timing Analysis Framework via LLVM Transformation.* ASE 2018 (tool) | Cache model put into LLVM IR, then KLEE | Concrete inputs from KLEE |
| [18] | Abacus | Bao, Wang, Li, Larus, Wu. *Abacus: Precise Side-Channel Analysis.* ICSE 2021 | Symbolic execution along one concrete trace, leakage per site | One real trace plus a solver check that another secret changes the address |
| [82] | ENCIDER | Yavuz, Fowze, Hernandez, Bai, Butler, Tian. *ENCIDER: Detecting Timing and Cache Side Channels in SGX Enclaves and Cryptographic APIs.* IEEE TDSC 20(2), 2023 | Concolic execution | Concrete inputs |
| [52] | CaType | Jiang, Bao, Wang, Liu, Zhang. *Cache Refinement Type for Side-Channel Detection of Cryptographic Software.* CCS 2022 | Refinement type inference on one concrete trace | A trace and the flagged site. Second input not always built |

### A2. Relational symbolic execution

The paper puts these in its verification class. Their main output is a
two-input counterexample, and any proof holds only up to a bound.

| Ref | Tool | Citation | Notes |
|---|---|---|---|
| [36] | Binsec/Rel | Daniel, Bardin, Rezk. *Binsec/Rel: Efficient Relational Symbolic Execution for Constant-Time at Binary-Level.* S&P 2020 | Binaries. Each leak comes with two inputs that agree on the public part. Paths explored up to a depth, fixed input size |
| [38] | Binsec/Rel (journal) | Daniel, Bardin, Rezk. *Binsec/Rel: Symbolic Binary Analyzer for Security with Applications to Constant-Time and Secret-Erasure.* ACM TOPS 26(2), 2023 | The "BINSEC" compared against in §5.2 |
| [42] | Relational symbolic execution | Farina, Chong, Gaboardi. *Relational Symbolic Execution.* PPDP 2019 | The underlying method. A framework, not a constant-time tool |

### A3. Spectre detection tools

Listed in §6 under micro-architecture, which the paper treats as orthogonal.

| Ref | Tool | Citation | Witness |
|---|---|---|---|
| [37] | Binsec/Haunted | Daniel, Bardin, Rezk. *Hunting the Haunter: Efficient Relational Symbolic Execution for Spectre with Haunted RelSE.* NDSS 2021 | Two-input counterexamples |
| [34] | Pitchfork | Cauligi, Disselkoen, von Gleissenthall, Tullsen, Stefan, Rezk, Barthe. *Constant-Time Foundations for the New Spectre Era.* PLDI 2020 | Violating paths from symbolic execution |
| [50] | SpecuSym | Guo, Chen, Li, Cheng, Wang, Wu, Zuo. *SpecuSym: Speculative Symbolic Execution for Cache Timing Leak Detection.* ICSE 2020 | Concrete inputs (KLEE) |
| [74] | KLEESpectre | Wang, Chattopadhyay, Biswas, Mitra, Roychoudhury. *KLEESpectre: Detecting Information Leakage through Speculative Cache Attacks via Symbolic Execution.* TOSEM 29(3), 2020 | Concrete inputs (KLEE) |
| [49] | Spectector | Guarnieri, Köpf, Morales, Reineke, Sánchez. *Spectector: Principled Detection of Speculative Information Flows.* S&P 2020 | Both: bounded proof or counterexample |

### A4. Detection by measuring leakage or execution cost

These detect leaks or compute leakage bounds. They do not give a site-level
input pair.

| Ref | Citation | Notes |
|---|---|---|
| [28] | Brennan, Saha, Bultan. *Symbolic Path Cost Analysis for Side-channel Detection.* ICSE 2018 Companion | Detection through the cost of each symbolic path. The paper groups it with time-balancing work |
| [17] | Bang, Aydin, Phan, Pasareanu, Bultan. *String Analysis for Side Channels with Segmented Oracles.* FSE 2016 | Symbolic execution plus model counting |
| [32] | Bultan. *Quantifying Information Leakage Using Model Counting Constraint Solvers.* VSTTE 2019 | Overview |
| [65] | Saha, Ghentiyala, Lu, Bang, Bultan. *Obtaining Information Leakage Bounds via Approximate Model Counting.* PLDI 2023 | Leakage bounds |

### A5. Survey

| Ref | Citation | Notes |
|---|---|---|
| [48] | Geimer, Vergnolle, Recoules, Daniel, Bardin, Maurice. *A Systematic Evaluation of Automated Tools for Side-Channel Vulnerabilities Detection in Cryptographic Libraries.* CCS 2023 | Compares many detection and verification tools on the same crypto code. Best starting point for choosing a witness generator |

## B. Proving, alarm-only or mitigation work in the paper

These are not detection tools.

- **Static analyses with alarms or bounds, no witness:**
  - [40] CacheAudit: Doychev et al., USENIX Security 2013.
  - [76] CacheS: Wang, Bao, Liu, Wang, Zhang, Wu, *Identifying Cache-Based Side Channels through Secret-Augmented Abstract Interpretation*, USENIX Security 2019. The paper calls its implementation unsound.
  - [26] Verasco CT analysis: Blazy, Pichardie, Trieu, JCS 2019.
  - [80] Wu and Wang, *Abstract Interpretation under Speculative Execution*, PLDI 2019.
  - [75] oo7: Wang, Chattopadhyay, Gotovchits, Mitra, Roychoudhury, TSE 47(11), 2021. Static taint that flags and patches Spectre sites.
- **Type systems and proofs:**
  - [21] Barthe et al., CCS 2014.
  - [77] CT-Wasm, POPL 2019.
  - [11] ct-verif, USENIX Security 2016.
  - [12] Almeida et al., self-composition, SCP 2013.
  - [10] MEE-CBC, FSE 2016.
  - [22] Barthe et al., constant-time preserving CompCert, POPL 2020.
- **k-safety and information-flow verification:**
  - [68] Cartesian Hoare logic.
  - [71] Terauchi and Aiken.
  - [81] Lazy self-composition.
- **Time-balancing:**
  - [14] Antonopoulos et al., decomposition, PLDI 2017.
  - [15] SideTrail, VSTTE 2018.
- **Mitigation by program transformation:**
  - [7] Agat, POPL 2000.
  - [35] FaCT, PLDI 2019.
  - [79] Wu, Guo, Schaumont, Wang, ISSTA 2018.
  - [27] Constantine, CCS 2021.
  - [73] Blade, POPL 2021.
  - [62] DeJITLeak, FSE 2022.
  - [39] ProSpeCT, USENIX Security 2023.
- **Other side channels (power, masking):** [20], [41], [43]–[47], [84].

## C. Detection tools not cited in the paper

From general knowledge, not checked against the paper.

- **dudect:** Reparaz, Balasch, Verbauwhede. *Dude, is my code constant time?* DATE 2017. Run-time measurements and a t-test. Statistical evidence.
- **Microwalk:** Wichelmann et al., ACSAC 2018, and **Microwalk-CI**, CCS 2022. Compare traces from random inputs. Cheap enough for CI.
- **CacheD:** Wang et al., USENIX Security 2017. Symbolic execution on traces plus a solver check.
- **CaSym:** Brotzman et al., S&P 2019. Cache-aware symbolic execution that finds and locates leaks.
- **ctgrind** (Langley, 2010) and **TIMECOP** (SUPERCOP): secrets treated as uninitialized memory under Valgrind or MemorySanitizer. Flags sites on real runs, no second input.
- **haybale-pitchfork:** LLVM IR version of Pitchfork.
- **Jancar et al.** *They're not that hard to mitigate: What Cryptographic Library Developers Think About Timing Attacks.* S&P 2022. Developer survey, complements [48].

## D. Relevance to CT-Prover's leftover sites

Tools that produce the witness defined above (two inputs, same public part,
different branch or address at the site):

- [51] ct-fuzz: LLVM level, same product construction as ct-verif.
- [36]/[38] Binsec/Rel: solver-built input pair, but on binaries.
- [70] CANAL, [50] SpecuSym, [74] KLEESpectre: KLEE on LLVM IR, concrete inputs.

Tools that confirm leaks without a pair per site: [78] DATA, [83] CacheQL,
[18] Abacus, [52] CaType, [82] ENCIDER, and dudect and Microwalk from
section C.
