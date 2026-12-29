# Proves #113: the link chain is explained (or gone), an interrupt in the
# precompile workload is rethrown while a bad data file still only warns, and the
# comment on CONFIDENCE says why the output keys are written by hand.
# Names the builder must use: none. The workload keeps a `try` on a line of its own.
include("kit.jl")
links = nodoc(parsed("src/links.jl"))
if has(links, x -> iscall(x, :isa) || (x isa Expr && x.head === :call && x.args[1] === :isa))
  need(occursin(r"\bisa\b|dispatch|chain|branch|closed"i, new_comments("src/links.jl")),
       "F0011: no new comment in src/links.jl says why the isa chain stays")
end

load(root) = jl(root, "-e", "using CapitalModel")
root = instantiate(tree("HEAD"))
p = joinpath(root, "src", "precompile.jl")
src = read(p, String)
m = match(r"(?m)^[ \t]*try[ \t]*(#.*)?$", src)
need(m !== nothing, "no `try` line in src/precompile.jl")
i = m.offset + ncodeunits(m.match)
write(p, src[1:(i - 1)] * "\n      throw(InterruptException())" * src[i:end])
r = load(root)
need(r.status != 0, "F0006: an InterruptException in the precompile workload is turned into a warning")
need(occursin("InterruptException", r.out * r.err), "loading failed for another reason: ", tail_(r.err))

root = instantiate(tree("HEAD"))
write(joinpath(root, "data", "assumptions.toml"), "not toml [\n")
r = load(root)
need(r.status == 0, "a bad data file stops the package loading: ", tail_(r.err))

c = new_comments("src/precompile.jl")
need(occursin(r"interrupt"i, c) && occursin(r"error"i, c),
     "F0006: the new comment in src/precompile.jl does not cover interrupts and other errors")

l = readlines("src/measures.jl")
i = findfirst(startswith("const CONFIDENCE"), l)
need(i !== nothing, "no const CONFIDENCE in src/measures.jl")
j = i - 1
while j >= 1 && startswith(l[j], "#"); global j -= 1; end
old = Set(comments(joinpath(tree(BASE), "src", "measures.jl")))
added = join([s for s in l[(j + 1):(i - 1)] if !(strip(s) in old)], " ")
need(occursin(r"hand|literal|written|built|construct|generat|interpolat|deriv|from (the|this) constant|from it"i, added),
     "F0020: the comment above CONFIDENCE does not say why the keys are not built from it")
