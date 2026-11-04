#!/bin/bash
# run.sh <name> <apply options...>: apply.py on the prebuilt P5_1 step-2 input, then the round loop.
SI=/home/ac7240/Documents/assignments/CT_Prover-wt/selective-inline/script/selective_inline
IN=/home/ac7240/Documents/assignments/CT_Prover/bech/Mbed-tls/RSA/one_and_two_and_three.step2/decrypt-bool-0.bpl
n=$1; shift; D=$(dirname $0)/$n; rm -rf $D; mkdir -p $D; cd $D
source ~/miniforge3/etc/profile.d/conda.sh; conda activate ctprover
export DOTNET_ROOT=$CONDA_PREFIX/lib/dotnet DOTNET_ROLL_FORWARD=LatestMajor
cp $IN b0.bpl; python3 $SI/apply.py b0.bpl --report si.json "$@" > si.log
i=0; cur=b0.bpl; start=$SECONDS
boogie /doModSetAnalysis /errorLimit 0 /timeLimit 3600 $cur > r0.txt
while python3 -c "import sys; sys.path.insert(0, '$SI'); import rounds; sys.exit(0 if rounds.pending('r$i.txt', '$cur') else 1)"; do
  python3 $SI/rounds.py r$i.txt $cur b$((i+1)).bpl promote.txt > /dev/null
  i=$((i+1)); cur=b$i.bpl
  boogie /doModSetAnalysis /errorLimit 0 /timeLimit 3600 $cur > r$i.txt
done
echo "rounds $((i+1)) seconds $((SECONDS-start)) final $cur r$i.txt" >> si.log
