# Speaker notes

## 1. Selective Inlining for Constant-Time Verification

• Hello everyone.
• My project builds on CT-Prover, a constant-time verifier published at FSE 2024 by Cai, Song and Chen.

• In one sentence: CT-Prover checks its programs as one big program where every function is copied into its caller.
• On large RSA code this never finishes.
• I changed it so that most functions are checked once, on their own, behind a contract, and only the functions that the security checks really need are copied.

• I will first explain the problem of timing side channels, then how CT-Prover works, then my method, and then the results, including the cases where my method loses precision.

## 2. Introduction: Timing Side-Channel Attacks

• Cryptographic code must not only compute the right result.
• It must also take the same time no matter what the secret key is.
• If the time depends on the secret, an attacker who only measures time can learn the key.

• These attacks are real.
• Lucky 13 recovered TLS plaintext because of one unbalanced branch.
• Brumley and Boneh recovered RSA private keys from OpenSSL over the network, because the sliding window exponentiation branches on key bits.
• And Lucky microseconds broke s2n-tls even after two fixes for Lucky 13.

• The common defense is constant-time programming.
• The rule is simple to state.
• Branches, loop conditions and memory addresses must not depend on secrets.
• But it is hard to check by hand, because it is a property of two runs of the program, not one run.
• That is why we need automatic tools, and CT-Prover is one of them.

• All of this is taken from the introduction of the CT-Prover paper.

## 3. Introduction: Constant-Time Security

• Here is the formal idea, again from the paper.

• Take two runs of the program.
• Both get the same public input L, but different secrets H1 and H2.
• During each run the attacker sees a sequence of observations: the value of every branch condition, every loop condition, and the address of every memory load and store.
• The program is constant-time secure if the two sequences are always equal.

• Every branch, loop and memory access in the program is a potential side-channel source.
• Most of them are harmless, because they only depend on public data.
• The job of the verifier is to decide, for each source, whether it can depend on the secret.

• The example at the bottom right is from the paper.
• BearSSL skips leading zero bytes of the secret prime in a while loop.
• The loop condition reads the secret, so the number of loop iterations tells the attacker how many leading zeros the prime has.
• CT-Prover found this one, and BearSSL confirmed it.

## 4. Related Work: Three Classes

• For related work I use the same three classes as the CT-Prover paper.

• The first class runs the program.
• Fuzzers, statistical tools, symbolic execution on traces.
• They are good at finding leaks, but they can never say there is no leak, because they only see the runs they tried.

• The second class is static analysis: abstract interpretation, taint analysis, type systems.
• These can prove there is no leak, but they over-approximate, so they report false alarms.

• The third class is verification.
• ct-verif makes two copies of the program and asks a verifier whether the two copies can observe different things.
• This is precise, but slow on large programs.

• CT-Prover is in the third class, but it first uses taint analysis to shrink the expensive check.
• My project is also in the third class.
• I do not change what is checked.
• I change how it is checked: one procedure at a time with contracts, instead of copying everything into one big program.

## 5. Background: How CT-Prover Works

• This is the overview figure from the paper.

• CT-Prover takes a C program where the user marks which inputs are secret, compiles it, and then runs three steps.
• Each step only looks at the sources the previous one could not clear.

• Step 1 is a fast taint analysis.
• It follows the secret through the program.
• Anything the secret cannot reach is safe.
• On most constant-time libraries this step alone proves everything.

• Step 2 is more precise.
• It gives every variable a taint bit, and at each remaining source it checks that the bit is zero.
• Unlike step 1, it can tell array element 3 from element 12.

• Step 3 is the real two-copy check.
• Two copies of the program run in lockstep with different secrets, and at each source still left it checks that both copies have the same value.

• Steps 2 and 3 are checked by a verifier.
• On the next slide I show the actual commands.

## 6. Background: What CT-Prover Runs

• This is what CT-Prover actually runs.
• The driver prints these commands, and I shortened them.

• Step 1 is the taint analysis.
• SVF computes pointer information, and Phasar runs the taint analysis on the LLVM code.

• If something is still tainted, SMACK translates the program into Boogie’s language.

• Boogie is the verifier that does all the hard work in steps 2 and 3.
• You give it a program with assert statements.
• It turns the whole program into one logical formula and asks the SMT solver Z3: can any of these asserts fail?
• It answers for each assert.

• BAM is the tool that builds the product programs.
• For step 2 it adds a taint bit to every variable and puts an assert at every source: “this bit must be zero”.
• Then Boogie checks it.
• CT-Prover also guesses loop invariants.
• The ones Boogie cannot prove are removed, and Boogie runs again, until nothing changes.

• For step 3, BAM keeps only the sources that failed in step 2, builds the two-copy product, and the same Boogie loop runs again.

• I will come back to these commands when I show what I added.

## 7. Background: Boogie Checks One Inlined Program

• One more detail about how Boogie is used, because this is where the problem comes from.

• SMACK marks every procedure “inline”.
• So Boogie does not check A, B and C separately.
• It copies C into A, and C again into B, then copies A and B into decrypt, and checks one big formula for the whole program.

• In this small picture that is fine.
• But copies multiply along call chains.
• Mbed TLS RSA decryption has 79 procedures, and after inlining Boogie sees more than nineteen thousand copied bodies in one formula.

• (If asked: A2 reported 21,267 from an older counter on an older file.
• 19,258 is the count from my tool on the current input.)

## 8. Problem: Where the Baseline Stops

• So where does the baseline stop?
• The paper itself says it.
• In Table 3, four RSA programs run out of time after six hours, for CT-Prover and for ct-verif.
• In my reproduction in A1, the other eleven rows matched the paper within about twelve percent, and these same four did not finish.

• P5_1, Mbed TLS RSA decryption, never finishes even the first Boogie call of step 2.
• The three BearSSL RSA programs finish step 2 and then run out of time in step 3.

• In A2 I looked for the reason.
• It is the size of the inlined program.
• One step-3 round on P6_16 takes up to one and a half hours, and 13 to 15 rounds are needed.
• As a quick test, I de-inlined 76 procedures of P5_1 by hand.
• Step 2 finished in ten seconds, but with extra alarms, because my hand choice lost information.

• So the research question: can we choose automatically which procedures to inline, check the others once with contracts, keep the result sound, and get the same answers as the stock tool where it finishes?

## 9. Contributions: What Changes in the Pipeline

• Here are the same commands again, now with my changes in blue.

• Number 1 is the main contribution.
• Before every Boogie call, in step 2 and in step 3, a new step, apply.py, rewrites the program.
• It decides which procedures stay inlined, and turns all the others into contracts.
• The round loop is extended so that it also drops my added clauses when Boogie cannot prove them.
• It is switched on with one flag; without the flag, CT-Prover runs exactly as before.

• Number 2 is a bug I found in the step that builds the step-2 product, the first BAM command.
• When the program computes x equals c question mark a colon b, a conditional expression, BAM gave x a taint bit of zero, even if c is secret.
• So a leak that goes through such an expression is silently lost.
• I found this on libgcrypt 1.6.3, where a real secret branch was missed.
• With the fix, it is reported.
• I also checked all 108 benchmarks: only two such expressions depend on a secret, and no published result changes.

• Number 3 adds loop invariants saying that public memory has the same value in both runs.
• On libgcrypt this removes 11 of 13 false alarms of the stock tool.

• The rest of the talk is mostly about number 1.

## 10. Method: Which Procedures Stay Inlined

• Here is the rule.
• It is the apply.py step from the previous slide.

• First, for each procedure, I compute what memory it can change.
• For example, “f fills the buffer its first parameter points to”.

• Second, I start from every assert and go backward.
• The assert reads some values.
• They come from assignments, from memory, from calls.
• I collect everything the asserts depend on.

• Third, I decide.
• Look at the picture.
• decrypt has an assert that checks a branch on x.
• f fills x.
• If f were not inlined, Boogie would forget what f wrote into x, and the assert would fail for no reason.
• So f stays inlined and is copied into decrypt as before.
• g only writes y, and no assert needs y.
• So g becomes a contract, and Boogie checks it once, on its own, instead of copying it into every caller.

• I repeat this until nothing changes, because inlining one procedure can make more things needed.

## 11. Method: What a Contract Contains

• A procedure that is not inlined keeps its body, and gets a contract.
• On the left is the shape, simplified.

• modifies lists the memory the procedure may change.
• At each call, Boogie forgets that memory.

• requires says what the procedure’s own asserts depend on.
• For example, “parameter p0 is public”, or “the memory cell at p1 plus 8 is public”.
• Boogie checks this at every call, in the caller’s full context.

• ensures says what does not change, so the caller does not lose everything after the call.

• The body stays, with its asserts, and Boogie checks it once, assuming the requires.

• Why is this still sound?
• A contract can only know less than the inlined copy.
• No assert is removed and no body is cut.
• So a bad choice can only cause an extra alarm, never a missed leak.
• And if Boogie cannot prove one of my clauses, the round loop removes it and runs again, the same way CT-Prover removes its own wrong loop invariants.

## 12. Example: Mbed TLS RSA Decrypt (P5_1)

• Now the worked example, P5_1, Mbed TLS RSA decryption.

• On the left is the code.
• This is sliding-window exponentiation.
• ei is a bit of the secret exponent, and line 1793 branches on it.
• This is the same pattern Brumley and Boneh attacked in OpenSSL.
• In A2 I confirmed the leak by running the real code: two keys that differ in one secret bit take this branch 128 times and 123 times.

• On the right is what my tool does.
• The stock tool inlines all 79 procedures, which gives more than nineteen thousand copies, and Boogie never finishes.
• My rule keeps 6 inlined and turns 73 into contracts.
• The exponentiation routine, which holds 154 of the 501 asserts, becomes a contract that requires its four parameters to be public, and its asserts, including line 1793, are checked once inside it.

• Steps 2 and 3 together take 199 seconds and about 200 megabytes.
• 42 locations are reported, and the known leak at 1793 is one of them.
• This is the first time step 3 has run on this program.

• (If asked: this starts from the authors’ SMACK output, because Phasar finds no taint on P5_1 in our environment, and uses the option --no-local-demand.
• See the backup slide.)

## 13. Evaluation: Questions and Setup

• For the evaluation I ask four questions, in the style of the paper.
• Same answers where the stock tool finishes, and an answer where it does not.
• The cost.
• How the gain changes with program size.
• And which part of the contract matters, and where we lose precision.

• The programs: the 15 programs of Table 3.
• They are real code, but I used them while developing, so they are not an independent test.
• Then 9 more real programs that reach step 2, which I did not use for tuning.
• And the libgcrypt programs I reduced from the real library.

• I left out 75 programs that the first taint step already proves, because on those my change is never used.

• Expected answers come from the stock tool where it finishes, from the native replay for the RSA leak, and from reading the code.
• Boogie is deterministic, so I ran each configuration once.
• The machine was shared, so times are noisy.

## 14. Results: The 15 Table 3 Programs

• This is the main result on the paper’s Table 3.
• The gray row groups the ten small AES and DES programs.
• They are not the interesting part, so I put them in one line: both versions take between twenty seconds and about a minute, and the alarm sets are identical.
• P5_11 is in this group.
• It is the one where selective is slowest, 85 against 38 seconds.

• The highlighted rows are the RSA programs.

• P6_27: the stock tool needed almost two hours in this run, selective needed 41 seconds and an eighth of the memory.
• In fairness, without the public-memory invariants stock P6_27 took 528 seconds, so part of this gap comes from the new invariants making stock step 3 slower.
• Selective reports one extra location in step 3, i32_reduce.c line 50.
• That is a small precision cost.

• P6_5, P6_16 and P6_19 now finish in about an hour, where the stock tool is killed after six hours.
• Their step-2 alarms are exactly the stock step-2 alarms, 71, 72 and 70.
• Step 3 finishes, but it reports the same set as step 2, so it does not clear anything extra.
• I come back to this in the limitations.

• P5_1 finishes in 199 seconds, with the known leak at line 1793 among the 42 locations.

• So: all fifteen finish, and where we can compare, the answers are the same except one location.

## 15. Results: Cost and Program Size

• This chart is about cost and size.
• The x axis is the size of the program after full inlining, how many bodies Boogie copies, on a log scale.
• The y axis is Boogie time for steps 2 and 3, also log scale.
• Each program has a gray dot for the stock tool and a blue dot for selective inlining.

• On the left are the small programs, under about forty copied bodies.
• There the two are close.
• Selective is often a few seconds slower, because when Boogie cannot prove one of my added clauses, the loop needs an extra run to remove it.

• On the right are the large ones.
• P6_27 goes from about 6600 seconds to 20.
• P5_1 goes from no result in six hours to about three minutes.
• curve25519 is a mixed case: time goes up from 39 to 65 seconds, but memory goes down from four gigabytes to half a gigabyte.

• Each dot is a different program, run once on a shared machine.
• So this is not a controlled scaling experiment.
• It shows that the benefit grows with size, but size is not the only factor.

## 16. Results: Where Precision Is Lost

• Which part of the contract matters?
• On the left, I remove one part at a time.
• Without the requires on parameters, P5_1 gets 47 failures instead of 38.
• Without the requires on memory cells, three AES and DES programs get one extra alarm each.
• Removing the frames changes nothing.
• So the requires are what carry the calling context into a contract.

• On the right are new programs I did not use for tuning.
• On five of them, the default setting gives extra alarms.
• For tls1_cbc and ChaCha20 the stock tool proves the program constant-time, so these are false alarms.
• This is a real weakness of my method.

• The bottom row shows why, for tls1_cbc.
• The assert reads s->s3->flags.
• That field is public, but it sits behind a second pointer.
• My requires can only name memory at a fixed offset from a parameter, so inside the contract this fact is unknown and the check fails.

• An option I already had, the context budget, inlines the call path to the procedures with the most asserts, up to 100 copied bodies.
• With it, all five give exactly the stock result, in 13 to 24 seconds.
• But it is a size limit, not an analysis, so I count it as a limitation.

## 17. Limitations and Future Work

• Now the limitations.

• First, the precision loss we just saw.
• Contracts cannot carry facts about memory behind a second pointer, and that causes false alarms on five of the nine new programs.
• The size budget fixes these, but it is not a real analysis.

• Second, the settings are not the same for every program.
• The large BearSSL programs need the ensures return policy, and P5_1 needs one more option and the authors’ SMACK file.

• Third, step 3 now finishes on the large programs, but it does not remove any alarm that step 2 left.
• So there the gain is that we get an answer, not a better answer.

• Fourth, the timing evidence is one run each on a shared machine.

• For future work, the natural next step is to let requires follow pointer chains, which my analysis already records.

• The second direction has just started on a separate branch.
• CT-Prover can only say “proved safe” or “not proved”.
• It never proves that a leak is real.
• I am working on producing a proof of the leak: two secrets that give different observations.
• For the RSA leak at line 1793 I already have a proof that the branch count differs for every blinding value, found in 24 seconds.

## 18. Conclusion

• To conclude.

• The reason four RSA programs time out in CT-Prover is that every procedure is inlined.

• With selective inlining, all four finish, and on the eleven that already worked the answers stay the same, with one small exception.

• Large programs become much cheaper.
• Small programs cost a few seconds more.

• Along the way I fixed a soundness bug in step 2, which brings back a real leak in libgcrypt.

• What remains open is memory behind pointers, and proving that the remaining alarms are real leaks.

• Thank you.
• I am happy to take questions.

## 19. Backup: Tracing One Reported Alarm

• Backup slide, for a question like “where does this number come from”.

• The input is the authors’ SMACK file.
• The products are built with the patched BAM.
• Then the pipeline’s own Boogie loop runs with my flag.

• In the last step-2 Boogie report there is an error at line 16937 of the program.
• That line is the assertion that the taint bit of variable i165 is zero, and the source location just before it says bignum.c line 1793.

• The script maps every failing assertion to its source location the same way.
• 46 failing assertions give 42 distinct locations, and the same 42 in step 3.

## 20. Backup: Is the Fast Result Vacuous?

• A natural question is: is the result fast because something is cut off?
• If a contract made an obligation unreachable, Boogie would prove it trivially.

• I checked this.
• There are no free clauses and no assume false in the final programs.
• And I replaced every obligation with assert false.
• If an obligation were unreachable, assert false would pass there.
• All of them fail, so all of them are reachable.

• The speed comes from size: about two hundred inlined bodies plus seventy-three small checks, against one check with nineteen thousand copies.

## 21. Backup: New Programs Without a Stock Result

• Backup, in case someone asks about the other new programs.
• For these five, I have selective results but no stock result from the same day, because I stopped the stock runs when the server was overloaded.
• The paper’s times are from a different machine, so I only show them for orientation.
• For Mbed TLS AES and the AEAD program, selective may well be slower than stock.
• I cannot say more without a fair stock run.

## 22. Backup: Two Pipeline Details

• Two details for questions.
• On the left, a small bug I found in the driver: because of a missing newline, a taint count of zero is never recognised, so steps 2 and 3 always run.
• It only costs time.

• On the right, why P5_1 uses the authors’ SMACK file.
• In our environment Phasar finds no taint on P5_1, so starting from C would give a meaningless result.
• The authors’ file has their taint, and from there the pipeline is the same.
• And the extra option: without it, my rule inlines too much on P5_1 and the run does not finish.
