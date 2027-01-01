# Throwaway edit of this clone: with SPOIL set, a refusal containing it reads "SPOILT".
sed -i 's/ArgumentError(/SpoiltArgErr(/g' src/*.jl
sed -i 's/^module CapitalModel$/&\nSpoiltArgErr(m) = ArgumentError(haskey(ENV, "SPOIL") \&\& occursin(ENV["SPOIL"], m) ? "SPOILT" : m)/' src/CapitalModel.jl
grep -q '^SpoiltArgErr' src/CapitalModel.jl
