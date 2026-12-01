#!/bin/bash
# run_one.sh <mode stock|si|sie> <name> <lib/dir> <stem>
# Whole pipeline (vfct_find_bug.py) on a copy of bech/<lib/dir>/<stem>.{c,ll,json}
# under $R/<mode>/<name>. Current defaults of this branch: bam-7 select fix and
# public-memory candidates (PUBMEM_INV = True).
#   stock: no --selinline
#   si:    --selinline, default options (--ret-policy inline)
#   sie:   --selinline, CT_SI_OPTS="--ret-policy ensures"
# CT_TO = time cap in seconds (default 21600, the paper's 6 h).
mode=$1; name=$2; libdir=$3; stem=$4
W=${CT_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}   # repository root
R=${CT_RUNS:-$W/final-project/results}   # run outputs go under $R/<mode>/<case>
lib=${libdir%%/*}
d=$R/$mode/$name/$libdir
rm -rf $R/$mode/$name; mkdir -p $d
cp $W/bech/$lib/config.json $R/$mode/$name/$lib/
cp $W/bech/$libdir/$stem.c $W/bech/$libdir/$stem.ll $W/bech/$libdir/$stem.json $d/
source "$(conda info --base)/etc/profile.d/conda.sh"; conda activate ctprover   # environments: reproduce/README.md
export CT_ROOT=$W CT_SKIP_BUILDBECH=1
export PATH="$CT_ROOT/script/vfct_analysis:$CT_ROOT/script:$CT_ROOT/smack/bin:$CT_ROOT/smack/build:$CT_ROOT/phasar/build/tools/phasar-llvm:$CT_ROOT/reproduce/bin:$CONDA_PREFIX/bin:$PATH"
export LD_LIBRARY_PATH="$(conda info --base)/envs/ctprover13/lib:$CONDA_PREFIX/lib" DOTNET_ROOT=$CONDA_PREFIX/lib/dotnet DOTNET_ROLL_FORWARD=LatestMajor DOTNET_MULTILEVEL_LOOKUP=0
flag=""; DRV=""; unset CT_SI_OPTS
case $mode in
  si)  flag=--selinline ;;
  sie) flag=--selinline; export CT_SI_OPTS="--ret-policy ensures" ;;
  sienp) flag=--selinline; export CT_SI_OPTS="--ret-policy ensures"; DRV=$R/nopub/vfct_find_bug.py ;;
  sib) flag=--selinline; export CT_SI_OPTS="--context-budget 100" ;;
  sinp) flag=--selinline; DRV=$R/nopub/vfct_find_bug.py ;;
esac
cd $d
echo "start $(date -Iseconds) mode $mode case $name $libdir $stem opts '${CT_SI_OPTS:-}' commit $(git -C $W rev-parse --short HEAD)" > meta.txt
/usr/bin/time -f "wall %e s, peak %M KB" timeout ${CT_TO:-21600} python3 ${DRV:-$CT_ROOT/script/vfct_analysis/vfct_find_bug.py} $flag > run.log 2>&1
echo "exit $?" >> run.log
echo "end $(date -Iseconds)" >> meta.txt
