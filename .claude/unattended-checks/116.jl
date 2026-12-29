# Proves #116: test/helpers.jl, included before the testsets, holds with, cor and
# near; each helper, the change-and-reload block, the new-business inflation loop
# and the measure = :foo refusal appear once; data/assumptions.toml is joined to a
# path once; cor is Pearson's; correlation thresholds are as at BASE; at most
# three bare refusals of load_assumptions are left; a commit message since BASE
# lists the removed assertions.
# Names the builder must use: test/helpers.jl, with, cor, near (all from #116),
# and in the commit message a line `Removed assertions:` followed by one entry
# for each removed assertion, in this format:
#   Removed assertions:
#   - <removed assertion>: covered by <surviving assertion>
include("kit.jl")
need(isfile("test/helpers.jl"), "no test/helpers.jl")
r = read("test/runtests.jl", String)
h, t = findfirst("\"helpers.jl\"", r), findfirst("\"testsets.jl\"", r)
need(h !== nothing && t !== nothing && first(h) < first(t), "runtests.jl does not include helpers.jl before testsets.jl")

function definitions(t, name)
  allnodes(t, x -> fname(x) === name ||
    (x isa Expr && x.head === :(=) && x.args[1] === name && x.args[2] isa Expr && x.args[2].head === :->))
end
for name in (:with, :m, :sd, :cor, :rk, :near, :said)
  n = sum(length(definitions(t, name)) for (_, t) in testfiles())
  need(n <= 1, name, " is defined ", n, " times in test/")
end
for name in (:with, :cor, :near)
  need(!isempty(definitions(nodoc(parsed("test/helpers.jl")), name)), name, " is not in test/helpers.jl")
end
defs_ = testnodes(x -> fname(x) !== nothing)

once(what, n) = need(n <= 1, what, " appears ", n, " times in test/")
once("the change-and-reload block (TOML.print)", length(testnodes(x -> iscall(x, :print) && has(x.args[1], y -> y === :TOML))))
once("a payment pattern (cumprod) helper", count(d -> has(d, y -> iscall(y, :cumprod)), defs_))
once("a carried-inflation (prod in sum) helper", count(d -> has(d, y -> iscall(y, :sum) && has(y, z -> iscall(z, :prod))), defs_))
column(x, f) = x isa Expr && x.head === :ref && x.args[1] isa Expr && x.args[1].head === :. && x.args[1].args[end] == QuoteNode(f)
loops = testnodes(x -> x isa Expr && x.head === :for)
once("the new-business loop (`net[:, 2] == gross[:, 2]` in a loop)",
     sum(l -> length(allnodes(l, x -> iscall(x, :(==)) && length(x.args) == 3 && column(x.args[2], :net) &&
                                      column(x.args[3], :gross) && x.args[2].args[end] === 2)), loops; init = 0))
n = length(testnodes(x -> x isa Expr && x.head === :kw && x.args[1] === :measure && x.args[2] == QuoteNode(:foo)))
need(n == 1, "measure = :foo appears ", n, " times")
n = length(testnodes(x -> ismacro(x, "@test_throws") && has(x, y -> iscall(y, :load_assumptions))))
need(n <= 3, n, " loose load_assumptions refusals are left; at most 3 may be")
# A joinpath naming both data and assumptions.toml; a copy elsewhere does not count.
part(x, p) = any(a -> a isa String && occursin(p, a), x.args[2:end])
once("data/assumptions.toml joined to a path",
     length(testnodes(x -> iscall(x, :joinpath) && part(x, r"(^|/)data($|/)") && part(x, "assumptions.toml"))))

box = Module(:Helpers)
Core.eval(box, :(using CapitalModel, Test, TOML, Random, Distributions))
Core.eval(box, :(include(p) = Base.include($box, p)))
Base.include(box, abspath("test/helpers.jl"))
x, y = [1.0, 2, 3, 4], [2.0, 4, 5, 9]
got = Base.invokelatest(Base.invokelatest(getglobal, box, :cor), x, y)
need(isapprox(got, 11 / sqrt(5 * 26); atol = 1e-12), "cor is not Pearson's correlation: ", got)

function thresholds(root)
  out = []
  for c in testnodes(x -> x isa Expr && x.head === :call && x.args[1] in (:<, :<=, :>, :>=) && length(x.args) == 3 &&
                          x.args[3] isa Real && has(x.args[2], y -> y isa Expr && y.head === :call && y.args[1] isa Symbol &&
                                                        startswith(string(y.args[1]), "cor")), root)
    push!(out, (c.args[1], c.args[3]))
  end
  out
end
now_, then = thresholds("."), thresholds(tree(BASE))
for k in unique(then)
  need(count(==(k), now_) >= count(==(k), then), "a correlation threshold ", k, " of ", BASE, " is gone or changed")
end
keeps_assertions()
need(occursin(r"(?m)^Removed assertions:[ \t]*\n(?:[ \t]*\n)*[ \t]*- \S", read(`git log $BASE..HEAD --format=%B`, String)),
     "no commit message since ", BASE, " has a line `Removed assertions:` with entries `- ...` under it")
