#!/bin/bash
# run_case.sh <mode stock|si> <case> <lib/dir> <stem> <outroot>
# Runs the whole pipeline on a copy of bech/<lib/dir>/<stem>.{c,ll,json} under
# <outroot>/<mode>/<case>. CT_TO sets the time cap in seconds (default 7200),
# CT_SI_OPTS passes options to apply.py. W is the worktree.
mode=$1; case=$2; libdir=$3; stem=$4; out=$5
W=/home/ac7240/Documents/assignments/CT_Prover-wt/selective-inline
lib=$(dirname $libdir)
d=$out/$mode/$case/$libdir
rm -rf $out/$mode/$case; mkdir -p $d
cp $W/bech/$lib/config.json $out/$mode/$case/$lib/
cp $W/bech/$libdir/$stem.c $W/bech/$libdir/$stem.ll $W/bech/$libdir/$stem.json $d/
source ~/miniforge3/etc/profile.d/conda.sh; conda activate ctprover
export CT_ROOT=$W CT_SKIP_BUILDBECH=1
export PATH="$CT_ROOT/script/vfct_analysis:$CT_ROOT/script:$CT_ROOT/smack/bin:$CT_ROOT/smack/build:$CT_ROOT/phasar/build/tools/phasar-llvm:$CT_ROOT/reproduce/bin:$CONDA_PREFIX/bin:$PATH"
export LD_LIBRARY_PATH="$HOME/miniforge3/envs/ctprover13/lib:$CONDA_PREFIX/lib" DOTNET_ROOT=$CONDA_PREFIX/lib/dotnet DOTNET_ROLL_FORWARD=LatestMajor DOTNET_MULTILEVEL_LOOKUP=0
flag=""; [ $mode = si ] && flag=--selinline
cd $d
/usr/bin/time -f "wall %e s, peak %M KB" timeout ${CT_TO:-7200} python3 $CT_ROOT/script/vfct_analysis/vfct_find_bug.py $flag > run.log 2>&1
echo "exit $?" >> run.log
