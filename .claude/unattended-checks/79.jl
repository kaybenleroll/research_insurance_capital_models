# Proves: the testset "reserve risk in the model" no longer sets or reads a local b outside `with`.
# Names the builder must use: `y5` for the old b.
include("ast.jl")
include("units.jl")
ts = Any[]
walk(x -> istest(x) && "reserve risk in the model" in x.args && push!(ts, x), parsed("test/runtests.jl"))
body = only(ts)
strip(x) = x isa Expr ? Expr(x.head, Any[strip(a) for a in x.args if !(a isa LineNumberNode) &&
  !(fname(a) === :with) && !(fname(a) !== nothing && has(a.args[1], ==(:b)))]...) : x
s = strip(body)
has(s, ==(:b)) && error("#79: the testset still sets or reads b outside with")
for e in (:(value_payments(y5, [1.0, 1.0]) ≈ (1.03 / 1.05)^0.5 + (1.03 / 1.05)^1.5),
          :(value_payments(y5, L) < sum(L) - 1))
  has(s, ==(clean(e))) || error("#79: missing assertion ", e)
end
has(s, x -> x isa Expr && x.head === :(=) && x.args[1] === :y5) || error("#79: y5 is not set")
