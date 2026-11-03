// expect: stock 0, no-cell-requires 1, default 0
// From P6_17 (BearSSL des_tab.c:251, `while (num_rounds -- > 0)` in
// br_des_tab_process_block): run (br_des_tab_cbcdec_run) loads
// ctx->num_rounds, which public_in makes public at the entry, and passes it
// to block (br_des_tab_process_block), which branches on it.
// Both become contracts.  block gets `requires {:si} ($i0.dup == 0)` for its
// parameter, but at the call in run the argument comes from memory, about
// which run knows nothing, so the requires fails, the round loop drops it,
// and the branch in block is an alarm.
// Fix (implemented): the cell that block's restated requires reads in run is
// demanded at run's entry (Analysis._requires_cells), so run restates it too
// (restated_cells), and the entry proves it.  It also needed the slice of run
// to keep the call to block although run has no obligation of its own
// (DemandSlice._cut_multi); before, such a procedure was cut to nothing and
// its callers' parameter requires never reached its entry.  Result:
//   procedure run(...); requires {:si} ($M.2.dup[$add.ref($p0, 392)] == 0);
//   procedure block(...); requires {:si} ($i0.dup == 0);
type i1 = int;
type i32 = int;
type ref = int;
var $M.2: [ref] i32;
var $M.2.dup: [ref] i1;
var $nondet: bool;
function {:inline} $load.i32(M: [ref] i32, p: ref) returns (i32) { M[p] }
function {:inline} $add.ref(p1: ref, p2: ref) returns (ref) { p1 + p2 }

procedure {:entrypoint} wrapper($p0: ref, $p0.dup: i1)
requires ($p0.dup == 0);
requires ($load.i32($M.2.dup, $add.ref($p0, 392)) == 0);
{
$bb0:
  call run($p0, $p0.dup);
  return;
}

procedure {:inline 1} run($p0: ref, $p0.dup: i1)
{
  var $i1: i32;
  var $i1.dup: i1;
$bb0:
  $i1 := $load.i32($M.2, $add.ref($p0, 392));
  $i1.dup := $load.i32($M.2.dup, $add.ref($p0, 392));
  call block($i1, $i1.dup);
  return;
}

procedure {:inline 1} block($i0: i32, $i0.dup: i1)
{
$bb0:
  havoc $nondet;
  assert ($nondet ==> ($i0.dup == 0));
  return;
}
