#!/bin/bash
cd $(dirname $0)
source ~/miniforge3/etc/profile.d/conda.sh; conda activate ctprover
export CT_ROOT=/home/ac7240/Documents/assignments/CT_Prover-wt/selective-inline
export PATH="$CT_ROOT/script/vfct_analysis:$CT_ROOT/script:$CT_ROOT/reproduce/bin:$CONDA_PREFIX/bin:$PATH"
export DOTNET_ROOT=$CONDA_PREFIX/lib/dotnet DOTNET_ROLL_FORWARD=LatestMajor DOTNET_MULTILEVEL_LOOKUP=0
export CT_SI_OPTS="--ret-policy ensures --no-local-demand"
/usr/bin/time -f "wall %e s, peak %M KB" timeout 21600 python3 driver.py > run.log 2>&1
echo "exit $?" >> run.log
