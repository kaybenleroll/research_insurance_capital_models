# Proves: reserve file names written once; reserves passed in and loaded once; a new test notices them ignored; outputs unchanged.
# Names the builder must use: keyword `reserves` of run_model and simulation_range.
include("ast.jl")
include("old.jl")
include("units.jl")
include("sandbox.jl")
n = Dict(s => 0 for s in ("triangle_property", "triangle_liability", "claims_inflation"))
for t in [code("src"); code("scripts")]
  walk(x -> x isa String && foreach(s -> occursin(s, x) && (n[s] += 1), collect(keys(n))), t)
end
all(==(1), values(n)) || error("#72: each reserve file name must be written once in src and scripts, found ", n)
es = top("test/runtests.jl")
any(x -> istest(x) && has(x, y -> y isa Expr && ((y.head === :kw && y.args[1] === :reserves) ||
    (y.head === :parameters && :reserves in y.args))), es) || error("#72: no testset passes reserves")
using CapitalModel
a = load_assumptions("data/assumptions.toml")
r = load_reserves(a)
function altered(t, f)
  p = copy(t.paid); p[:, 2:end] .*= f
  Triangle(p; tail = t.tail)
end
q = (property = altered(r.property, 1.3), liability = altered(r.liability, 1.3))
base = run_model(a; years = 500, seed = 3)
same = run_model(a; years = 500, seed = 3, reserves = r)
other = run_model(a; years = 500, seed = 3, reserves = q)
same.gross == base.gross && same.net == base.net || error("#72: passing load_reserves(a) changes the result")
col(y, c) = y.gross[:, findfirst(==(c), y.classes)]
for c in ("property", "liability", "reserve_property", "reserve_liability")
  col(other, c) != col(base, c) || error("#72: altered triangles leave ", c, " unchanged")
end
x = simulation_range(a; years = 500, seed = 3, batches = 3)
x == simulation_range(a; years = 500, seed = 3, batches = 3, reserves = r) || error("#72: simulation_range default differs")
x != simulation_range(a; years = 500, seed = 3, batches = 3, reserves = q) || error("#72: simulation_range ignores reserves")
const CALLS = Ref(0)
const R = r
Core.eval(CapitalModel, :(load_reserves(a::Assumptions; dir::AbstractString = "") = ($CALLS[] += 1; $R)))
simulation_range(a; years = 50, seed = 3, batches = 3)
CALLS[] == 1 || error("#72: simulation_range loads the reserves ", CALLS[], " times, not once")
CALLS[] = 0
run_model(a; years = 50, seed = 3, reserves = r)
simulation_range(a; years = 50, seed = 3, batches = 3, reserves = r)
CALLS[] == 0 || error("#72: reserves are loaded although they were passed in")
CALLS[] = 0
run_model(a; years = 50, seed = 3)
CALLS[] == 1 || error("#72: run_model loads the reserves ", CALLS[], " times, not once")
new, setup = candidate("test/runtests.jl")
passing = filter(x -> has(x, y -> y isa Expr && ((y.head === :kw && y.args[1] === :reserves) ||
  (y.head === :parameters && :reserves in y.args))), new)
function prepend(funs, stmt)
  go(x) = if fname(x) in funs
    Expr(x.head, x.args[1], Expr(:block, stmt, x.args[2]))
  elseif x isa Expr
    Expr(x.head, Any[go(a) for a in x.args]...)
  else
    x
  end
  go
end
passes(load(pwd()), passing, setup) || error("#72: the testsets passing reserves fail on their own")
fixed_triangle = :(t = Triangle([100.0 200 260 280; 110 240 300 NaN; 90 170 NaN NaN; 120 NaN NaN NaN]))
for (what, mutate) in (("run_model ignores the reserves passed to it", prepend((:run_model,), :(reserves = load_reserves(a)))),
    ("new business no longer depends on the triangles", prepend((:payment_pattern,), :(return [0.5, 0.5]))),
    ("the reserve columns no longer depend on the triangles", prepend((:simulate_reserve, :expected_payments), fixed_triangle)))
  passes(load(pwd(), mutate), passing, setup) && error("#72: the new testsets still pass when ", what)
end
include("same.jl")
