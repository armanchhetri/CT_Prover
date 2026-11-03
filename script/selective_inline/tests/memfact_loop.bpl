// expect: stock 0, no-cell-requires 1, default 0
// From P4_3/P4_4 (Tongsuo aes_core.c:1748 and :1556, `if (--r == 0)` in
// AES_decrypt/AES_encrypt): r = key->rounds >> 1, and public_in makes the
// field key->rounds public at the entry.  bam checks the branch at the end of
// the loop body and adds `r.dup == 0` as a candidate loop invariant.
// Stock: the invariant holds on entry (from the entry's requires) and the
// branch is proved.  As a contract, aes has no fact about $M.1.dup, so the
// invariant fails on entry, the round loop drops it, and the branch is an alarm.
// Fix (implemented, restated_cells): restate the cell the invariant's initial
// value is read from on the contract,
//   requires {:si} ($M.1.dup[$add.ref($p0, 240)] == 0);
// which the entry's requires proves at the call.
type i1 = int;
type i32 = int;
type ref = int;
var $M.1: [ref] i32;
var $M.1.dup: [ref] i1;
var $nondet: bool;
function {:inline} $load.i32(M: [ref] i32, p: ref) returns (i32) { M[p] }
function {:inline} $add.ref(p1: ref, p2: ref) returns (ref) { p1 + p2 }

procedure {:entrypoint} wrapper($p0: ref, $p0.dup: i1)
requires ($p0.dup == 0);
requires ($load.i32($M.1.dup, $add.ref($p0, 240)) == 0);
{
$bb0:
  call aes($p0, $p0.dup);
  return;
}

procedure {:inline 1} aes($p0: ref, $p0.dup: i1)
{
  var $i1: i32;
  var $i1.dup: i1;
$bb0:
  $i1 := $load.i32($M.1, $add.ref($p0, 240));
  $i1.dup := $load.i32($M.1.dup, $add.ref($p0, 240));
  goto $bb1;
$bb1:
  assert {:shadow_invariant} ($i1.dup == 0);
  $i1 := $i1 - 1;
  $i1.dup := $i1.dup;
  havoc $nondet;
  assert ($nondet ==> ($i1.dup == 0));
  goto $bb2, $bb3;
$bb2:
  assume $i1 != 0;
  goto $bb1;
$bb3:
  assume $i1 == 0;
  return;
}
