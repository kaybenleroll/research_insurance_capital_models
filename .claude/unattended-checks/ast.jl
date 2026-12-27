# Proves: nothing itself; instantiates the project and reads Julia source as syntax trees.
# Names the builder must use: none.
using Pkg
Pkg.instantiate(io = devnull)
files(d) = sort([joinpath(r, f) for (r, _, fs) in walkdir(d) for f in fs if endswith(f, ".jl")])
parsed(p) = Meta.parseall(read(p, String); filename = abspath(p))
isdoc(x) = x isa Expr && x.head === :macrocall && x.args[1] isa GlobalRef && x.args[1].name === Symbol("@doc")
nodoc(x) = isdoc(x) ? nodoc(x.args[end]) : x isa Expr ? Expr(x.head, map(nodoc, x.args)...) : x
walk(f, x) = (f(x); x isa Expr && foreach(a -> walk(f, a), x.args); nothing)
has(x, p) = p(x) || (x isa Expr && any(a -> has(a, p), x.args))
code(d) = [nodoc(parsed(f)) for f in files(d)]
function fname(x)
  (x isa Expr && x.head in (:function, :(=))) || return nothing
  s = x.args[1]
  while s isa Expr && s.head in (:where, :(::)); s = s.args[1]; end
  s isa Expr && s.head === :call && s.args[1] isa Symbol ? s.args[1] : nothing
end
function defs(d)
  out = Dict{Symbol, Vector{Any}}()
  foreach(t -> walk(x -> (n = fname(x); n === nothing || push!(get!(out, n, []), x)), t), code(d))
  out
end
# definitions at the top level of a file or module only, not closures
function topdefs(d)
  out = Dict{Symbol, Vector{Any}}()
  function go(x)
    x isa Expr || return
    n = fname(x)
    n === nothing ? (x.head in (:toplevel, :module, :block, :macrocall) && foreach(go, x.args)) : push!(get!(out, n, []), x)
  end
  foreach(go, code(d))
  out
end
