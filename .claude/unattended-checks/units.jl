# Proves: nothing itself; splits test files into testsets and their setup.
# Names the builder must use: none.
istest(x) = x isa Expr && x.head === :macrocall && x.args[1] === Symbol("@testset")
clean(x) = x isa Expr ? Expr(x.head, Any[clean(a) for a in x.args if !(a isa LineNumberNode)]...) : x
function top(p)
  es = Any[]
  for x in parsed(p).args
    x isa Expr || continue
    if x.head === :call && x.args[1] === :include && x.args[end] isa String
      append!(es, top(joinpath(dirname(p), x.args[end])))
      continue
    end
    body = istest(x) ? x.args[end] : nothing
    if body isa Expr && body.head === :block && count(istest, body.args) >= 10
      append!(es, filter(a -> a isa Expr, body.args))
    else
      push!(es, x)
    end
  end
  es
end
local_(x) = x isa Expr ? (x.head === :. && x.args[1] === :CapitalModel ? Expr(:., :., x.args...) : Expr(x.head, map(local_, x.args)...)) : x
setup_(x) = x isa Expr && x.head in (:using, :import) ? local_(x) : x
mentions(x, s) = has(x, y -> y === Symbol(s) || (y isa String && occursin(string(s), y)) || (y isa QuoteNode && y.value === Symbol(s)))
