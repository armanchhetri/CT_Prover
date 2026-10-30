#!/bin/bash

# not a Makefile: remove stale IR first
rm -rf *.bc
rm -rf *.ll


build(){
# deps, source, headfile_path, otherflg

finalbc=${source//.c/.bc}
finalll=${source//.c/.ll}
# library files
for i in ${deps[@]}; do
clang-12 -c -emit-llvm -O0 -g -gcolumn-info -Xclang -disable-O0-optnone -fcolor-diagnostics $headfile_path $otherflg $i
done

# wrapper file
clang-12 -c -emit-llvm -O0 -g -gcolumn-info -Xclang -disable-O0-optnone -fcolor-diagnostics $headfile_path -I../../../smack/share/smack/include $source

# link
if [ ${#deps[@]} -ne 0 ]; then
llvm-link-12 *.bc -o $finalbc
fi

llvm-dis-12 $finalbc
opt-12 -mem2reg -S $finalll -o $finalll

rm *.bc

}



# the four settings
deps=( ../src/toy_priv.c
       ../src/toy_modpow.c )

source=decrypt.c

headfile_path="-I../src"

otherflg=""

build deps, source, headfile_path, otherflg

########################
