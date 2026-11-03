// expect: stock 0, no-cell-requires 1, default 0
// Precision lost by de-inlining: a fact about memory known at the entry.
// Shape of the toy's bool product (bam-7): the entry's public_in makes the
// field sk->plen public, and toy_rsa_private branches on it (toy_priv.c:20).
// Stock (priv inlined): the obligation holds.  Selective inlining: priv has
// no relevant call, so it becomes a contract checked on its own, where the
// fact about $M.0.dup is unknown.
// Fix (implemented, restated_cells): restate the cell on the contract,
//   requires {:si} ($M.0.dup[$add.ref($p0, 12)] == 0);
// which the entry's requires proves at the call.
type i1 = int;
type i32 = int;
type ref = int;
var $M.0: [ref] i32;
var $M.0.dup: [ref] i1;
var $nondet: bool;
function {:inline} $load.i32(M: [ref] i32, p: ref) returns (i32) { M[p] }
function {:inline} $add.ref(p1: ref, p2: ref) returns (ref) { p1 + p2 }

procedure {:entrypoint} wrapper($p0: ref, $p0.dup: i1)
requires ($p0.dup == 0);
requires ($load.i32($M.0.dup, $add.ref($p0, 12)) == 0);
{
$bb0:
  call priv($p0, $p0.dup);
  return;
}

procedure {:inline 1} priv($p0: ref, $p0.dup: i1)
{
  var $p1: ref;
  var $p1.dup: i1;
  var $i2: i32;
  var $i2.dup: i1;
$bb0:
  $p1 := $add.ref($p0, 12);
  $p1.dup := $p0.dup;
  $i2 := $load.i32($M.0, $p1);
  $i2.dup := $load.i32($M.0.dup, $p1);
  havoc $nondet;
  assert ($nondet ==> ($i2.dup == 0));
  return;
}
