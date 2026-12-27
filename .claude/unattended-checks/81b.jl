# Proves: new tests notice the other input checks, each field and bound of the rules, the tie order and four-year values.
# Names the builder must use: none; the four-origin-year test needs a triangle with scatter.
include("ast.jl")
include("old.jl")
include("units.jl")
include("sandbox.jl")
include("mutate81.jl")
for (fun, frag, key) in ((:read_triangle, "is empty", "read_triangle"), (:read_triangle, "start with origin_year", "read_triangle"),
    (:read_rates, "header must be calendar_year", "read_rates"), (:read_rates, "length(f) == 2", "read_rates"),
    (nothing, "at least two origin years", "Triangle"), (nothing, "no scatter", "simulate_reserve"),
    (:yield_changes, "years must be at least 0", "yield_changes"), (:yield_changes, "ntasks must be", "yield_changes"),
    (:default_losses, "ntasks must be", "default_losses"), (:operational_losses, "ntasks must be", "operational_losses"),
    (:link_scores, "n must be at least 0", "link_scores"), (:fixed, "digits must be at least 0", "fixed"),
    (nothing, "at least four origin years", "mack_errors"))
  hits = Ref(0)
  try_one(string(fun, ": ", frag), key, message(fun, frag, hits), hits)
end
for (from, to, key) in (("v isa Bool", false, "load_assumptions"), ("isfinite(v)", true, "load_assumptions"), ("n >= 4", :(n >= 5), "mack_errors"))
  hits = Ref(0)
  try_one(from * " made " * string(to), key, swap(from, to, hits), hits)
end
tie(m) = Core.eval(m, quote
  function link_order(x1::AbstractVector, x2::AbstractVector, s::AbstractMatrix)::Vector{Int}
    n = length(x1)
    r1 = invperm(sortperm(s[:, 1])); r2 = invperm(sortperm(s[:, 2]))
    p1 = sortperm(collect(zip(x1, n:-1:1))); p2 = sortperm(collect(zip(x2, n:-1:1)))
    idx = Vector{Int}(undef, n)
    for k in 1:n; idx[p1[r1[k]]] = p2[r2[k]]; end
    idx
  end
end)
try_one("link_order: ties taken in reverse row order", "link_years", identity, Ref(1), tie)
# each field, id and bound of the value rules, dropped one at a time; a test of
# main may already cover one, so those testsets run too
before_tests = [x for x in top("test/runtests.jl") if istest(x) && clean(x) in BEFORE && mentions(x, "load_assumptions")]
function shorten(all_of, gone, hits)
  go(x) = if x isa Expr && x.head === :tuple && all(a -> a isa String, x.args) && Set(x.args) == Set(all_of)
    hits[] += 1; Expr(:tuple, filter(!=(gone), x.args)...)
  elseif x isa Expr
    Expr(x.head, Any[go(a) for a in x.args]...)
  else
    x
  end
  go
end
function unbound(to, hits)
  inside(x) = x isa Expr && x.head === :comparison && x.args == Any[0, :<=, :v, :<=, 1] ? (hits[] += 1; to) :
    x isa Expr ? Expr(x.head, Any[inside(a) for a in x.args]...) : x
  go(x) = guard(x) && occursin("carry_over must be a number", string(x)) ? inside(x) :
    x isa Expr ? Expr(x.head, Any[go(a) for a in x.args]...) : x
  go
end
function try_rule(name, mutate, hits)
  mod = load(pwd(), mutate)
  hits[] == 0 && return
  order = [sort(new; by = x -> !mentions(x, "load_assumptions")); before_tests]
  passes(mod, order, setup) && survive(name)
end
for group in (["unit", "owner", "reason", "disproof"], ["link.rho", "link.reserve_property.rho", "link.reserve_liability.rho"],
    ["credit.default_probability", "credit.default_probability_stressed", "credit.loss_given_default"]), gone in group
  hits = Ref(0)
  try_rule(gone * " has no rule of its own", shorten(group, gone, hits), hits)
end
for (what, to) in (("carry_over below 0 accepted", :(v <= 1)), ("carry_over above 1 accepted", :(0 <= v)))
  hits = Ref(0)
  try_rule(what, unbound(to, hits), hits)
end
# the errors of a four-year triangle must be checked against a value
function scaled(hits)
  go(x, inside) = if inside && x isa Expr && x.head === :tuple && x.args == Any[:f, :s, :s2]
    hits[] += 1; :((f, s, n == 4 ? 1.5 .* s2 : s2))
  elseif x isa Expr
    now = inside || fname(x) === :mack_parameters
    Expr(x.head, Any[go(a, now) for a in x.args]...)
  else
    x
  end
  x -> go(x, false)
end
hits = Ref(0)
try_one("four origin years: the errors change and no value notices", "mack_errors", scaled(hits), hits)
found >= 6 || error("#81: only ", found, " of the input checks were found")
isempty(survived) || error("#81: no test notices: ", join(survived, "; "))
