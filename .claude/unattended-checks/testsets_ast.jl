# Proves: nothing itself; finds testsets in the test files, for 116 to 119.
# Names the builder must use: none.
testsets(t) = allnodes(t, x -> ismacro(x, "@testset"))
title(ts) = (a = [y for y in ts.args if y isa String]; isempty(a) ? "" : a[1])
# A testset's body without the testsets nested in it.
own(x) = x isa Expr ? Expr(x.head, Any[own(a) for a in x.args if !ismacro(a, "@testset")]...) : x
own_body(ts) = own(ts.args[end])
function direct(x, out = Any[])
  x isa Expr || return out
  for a in x.args
    ismacro(a, "@testset") ? push!(out, a) : direct(a, out)
  end
  out
end
