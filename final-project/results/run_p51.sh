#!/bin/bash
# run_p51.sh <mode stock|sie>
# P5_1 from the authors' SMACK output (decrypt.bpl, their Phasar taint, 501 tainted
# values), because Phasar finds no taint on P5_1 in this environment. Same steps as
# vfct_find_bug.one_and_two_and_three after SMACK: bam-7 bool product (with the select
# fix), bam-5 shadow product, public-memory candidates, then findbuginboogie.
#   stock: findbuginboogie without --selinline
#   sie:   --selinline, CT_SI_OPTS="--ret-policy ensures --no-local-demand"
mode=$1
W=${CT_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}   # repository root
R=${CT_RUNS:-$W/final-project/results}   # run outputs go under $R/<mode>/<case>
IN=$W/bech/Mbed-tls/RSA/one_and_two_and_three/decrypt.bpl   # authors' SMACK output (MD5 d5b76387...)
d=$R/$mode/P5_1/Mbed-tls/RSA
rm -rf $R/$mode/P5_1; mkdir -p $d/one_and_two_and_three
cp $IN $d/one_and_two_and_three/decrypt.bpl
cp $W/bech/Mbed-tls/RSA/decrypt.c $W/bech/Mbed-tls/RSA/decrypt.json $d/
source "$(conda info --base)/etc/profile.d/conda.sh"; conda activate ctprover   # environments: reproduce/README.md
export CT_ROOT=$W
export PATH="$CT_ROOT/script/vfct_analysis:$CT_ROOT/script:$CT_ROOT/reproduce/bin:$CONDA_PREFIX/bin:$PATH"
export DOTNET_ROOT=$CONDA_PREFIX/lib/dotnet DOTNET_ROLL_FORWARD=LatestMajor DOTNET_MULTILEVEL_LOOKUP=0
flag=""; unset CT_SI_OPTS
[ $mode = sie ] && { flag=--selinline; export CT_SI_OPTS="--ret-policy ensures --no-local-demand"; }
cd $d
echo "start $(date -Iseconds) mode $mode case P5_1 authors-input opts '${CT_SI_OPTS:-}' commit $(git -C $W rev-parse --short HEAD) input-md5 $(md5sum < $IN | cut -c1-32)" > meta.txt
cat > driver.py <<EOF
import os, sys, time
sys.argv = ["findbuginboogie.py"] + (["$flag"] if "$flag" else [])
sys.path.insert(0, os.path.join(os.environ["CT_ROOT"], "script", "vfct_analysis"))
import findbuginboogie
print(findbuginboogie.findbuginboogie("decrypt"))
EOF
(
  cd one_and_two_and_three
  ruby -I $W/bam/bam-7/lib $W/bam/bam-7/bin/bam --shadowing decrypt.bpl -o decrypt-bool-0.bpl
  ruby -I $W/bam/bam-5/lib $W/bam/bam-5/bin/bam --shadowing decrypt.bpl -o decrypt-tmp.bpl
  python3 $W/script/vfct_analysis/public_mem_inv.py . decrypt
) > prep.log 2>&1
/usr/bin/time -f "wall %e s, peak %M KB" timeout ${CT_TO:-21600} python3 driver.py > run.log 2>&1
echo "exit $?" >> run.log
echo "end $(date -Iseconds)" >> meta.txt
