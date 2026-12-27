# Proves: in_tasks holds the only Threads.@spawn, all seven simulate functions use it, results unchanged.
# Names the builder must use: none.
include("ast.jl")
include("old.jl")
spawn(x) = x isa Expr && x.head === :macrocall && occursin("@spawn", string(x.args[1]))
n = 0
foreach(t -> walk(x -> spawn(x) && (global n += 1), t), code("src"))
n == 1 || error("#76: Threads.@spawn appears ", n, " times in src, not once")
d = defs("src")
haskey(d, :in_tasks) && any(x -> has(x, spawn), d[:in_tasks]) || error("#76: the one @spawn is not in in_tasks")
for f in (:simulate_losses, :inflation_factors, :yield_changes, :default_losses, :operational_losses, :simulate_reserve, :simulate_ultimate)
  any(x -> has(x, ==(:in_tasks)), d[f]) || error("#76: ", f, " does not use in_tasks")
end
using CapitalModel
O = Module(:O)
Base.include(O, joinpath(OLD, "src", "CapitalModel.jl"))
oc = Base.invokelatest(getglobal, O, :CapitalModel)
function results(M, k)
  g(s) = Base.invokelatest(getproperty, M, s)
  c(s, args...; kw...) = Base.invokelatest(g(s), args...; kw...)
  a = c(:load_assumptions, "data/assumptions.toml")
  t = c(:load_reserves, a).liability
  l = c(:simulate_losses, a; years = 400, seed = 5, ntasks = k)
  f = c(:inflation_factors, a; years = 400, seed = 5, ntasks = k)
  cat = l.catastrophe[:, 1]
  (l.attritional, l.large, l.catastrophe, f,
   c(:yield_changes, a, f; years = 400, seed = 5, ntasks = k),
   c(:default_losses, a, cat, cat; seed = 5, ntasks = k),
   c(:operational_losses, a, cat; seed = 5, ntasks = k),
   c(:simulate_reserve, t; years = 400, seed = 5, name = "liability", ntasks = k),
   c(:simulate_ultimate, t; years = 400, seed = 5, name = "liability", ntasks = k))
end
for k in (1, 2, 7, 500)
  results(CapitalModel, k) == results(oc, k) || error("#76: results differ from 85fba91 at ntasks = ", k)
end
a = load_assumptions("data/assumptions.toml")
t = load_reserves(a).liability
M = CapitalModel
for f in (() -> simulate_losses(a; years = 3, seed = 1, ntasks = 0), () -> inflation_factors(a; years = 3, seed = 1, ntasks = 0),
          () -> M.yield_changes(a, nothing; years = 3, seed = 1, ntasks = 0), () -> M.default_losses(a, [1.0], [1.0]; seed = 1, ntasks = 0),
          () -> M.operational_losses(a, [1.0]; seed = 1, ntasks = 0), () -> simulate_reserve(t; years = 3, seed = 1, name = "x", ntasks = 0),
          () -> simulate_ultimate(t; years = 3, seed = 1, name = "x", ntasks = 0))
  e = try f(); nothing catch x; x end
  e isa ArgumentError && occursin("ntasks must be at least 1", e.msg) || error("#76: ntasks = 0 gives ", e)
end
