# Proves: the module exports the same names as at 85fba91. A guard beside the issue's own check.
# Names the builder must use: none; new names stay unexported.
include("old.jl")
using CapitalModel
O = Module(:O)
Base.include(O, joinpath(OLD, "src", "CapitalModel.jl"))
names(CapitalModel) == Base.invokelatest(names, Base.invokelatest(getglobal, O, :CapitalModel)) ||
  error("the exported names changed; new names must stay unexported")
