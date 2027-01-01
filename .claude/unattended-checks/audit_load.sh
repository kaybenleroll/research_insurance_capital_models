export JULIA_PKG_PRECOMPILE_AUTO=0
julia --project=. -e 'using Pkg; Pkg.instantiate()'
o=$(julia --project=. --threads=4 -e 'using CapitalModel' 2>&1) || { echo "$o"; exit 1; }
case $o in *'precompile workload failed'*) echo "$o"; exit 1;; esac
