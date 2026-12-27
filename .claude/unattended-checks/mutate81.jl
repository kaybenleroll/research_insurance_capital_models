# Proves: nothing itself; breaks one input check at a time for 81a.jl and 81b.jl.
# Names the builder must use: none.
new, setup = candidate("test/runtests.jl")
isempty(new) && error("#81: no new or changed testset")
here = load(pwd())
passes(here, new, setup) || error("#81: the new testsets fail on their own")
thrown(x) = x isa Expr && x.head === :call && x.args[1] === :ArgumentError
quiet(x) = thrown(x) ? Expr(:call, :ArgumentError, "mutated") :
  x isa Expr ? Expr(x.head, Any[quiet(a) for a in x.args]...) : x
guard(x) = x isa Expr && (x.head === :|| || (x.head === :call && x.args[1] === :throw))
function message(fun, frag, hits)
  text(x) = x isa String || (x isa Expr && x.head === :string)
  go(x, inside) = if inside && text(x) && occursin(frag, string(x))
    hits[] += 1; "mutated"
  elseif !(x isa Expr)
    x
  elseif inside && frag == "length(f) == 2" && guard(x) && has(x, thrown) && occursin(frag, string(x))
    hits[] += 1; quiet(x)
  else
    now = inside || (fun !== nothing && fname(x) === fun)
    Expr(x.head, Any[go(a, now) for a in x.args]...)
  end
  x -> go(x, fun === nothing)
end
function swap(from, to, hits)
  go(x) = string(x) == from ? (hits[] += 1; to) : x isa Expr ? Expr(x.head, Any[go(a) for a in x.args]...) : x
  go
end
found = 0
survived = String[]
# each survivor costs a full run of the testsets: stop at three, well inside the time limit
survive(name) = (push!(survived, name); length(survived) >= 3 && error("#81: no test notices: ", join(survived, "; ")))
function try_one(name, key, mutate, hits, after = m -> nothing)
  mod = load(pwd(), mutate)
  hits[] == 0 && return
  after(mod)
  global found += 1
  order = sort(new; by = x -> !mentions(x, key))
  passes(mod, order, setup) && survive(name)
end
