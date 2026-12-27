# Proves: nothing itself; runs new or changed testsets against a source tree.
# Names the builder must use: none.
const BEFORE = Set(clean(x) for x in top(joinpath(OLD, "test", "runtests.jl")) if istest(x))
function expand(x, dir, f)
  x isa Expr || return x
  if x.head === :call && x.args[1] === :include
    p = joinpath(dir, x.args[2])
    return Expr(:toplevel, Any[expand(a, dirname(p), f) for a in nodoc(parsed(p)).args]...)
  end
  Expr(x.head, Any[expand(a, dir, f) for a in x.args]...)
end
function load(root, mutate = identity)
  file = joinpath(root, "src", "CapitalModel.jl")
  ex = only(a for a in nodoc(parsed(file)).args if a isa Expr && a.head === :module)
  host = Module(:Host)
  Core.eval(host, mutate(expand(ex, dirname(file), identity)))
  Base.invokelatest(getglobal, host, :CapitalModel)
end
unbase(x) = x isa Expr ? (x.head === :. && x.args[1] === :Base && x.args[2] isa QuoteNode && x.args[2].value in (:pkgdir, :pathof) ?
  x.args[2].value : Expr(x.head, Any[unbase(a) for a in x.args]...)) : x
function passes(mod, units, setup; root = pwd())
  t = Module(:Sandbox)
  Core.eval(t, :(using Test, Distributions, Random, TOML))
  Core.eval(t, :(const CapitalModel = $mod))
  Core.eval(t, :(using .CapitalModel))
  # the module is not a loaded package here, so say where its tree is
  Core.eval(t, :(pkgdir(m::Module, p::AbstractString...) = m === CapitalModel ? joinpath($root, p...) : Base.pkgdir(m, p...)))
  Core.eval(t, :(pathof(m::Module) = m === CapitalModel ? joinpath($root, "src", "CapitalModel.jl") : Base.pathof(m)))
  redirect_stdio(stdout = devnull, stderr = devnull) do
    for d in setup
      try Core.eval(t, unbase(setup_(d))) catch end
    end
    for u in units
      try Core.eval(t, unbase(u)) catch; return false end
    end
    true
  end
end
function candidate(path)
  es = top(path)
  ([x for x in es if istest(x) && !(clean(x) in BEFORE)], [x for x in es if !istest(x)])
end
