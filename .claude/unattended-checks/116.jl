# Proves #116: test/helpers.jl, included before the testsets, holds with, cor and
# near; each helper, the change-and-reload block, the new-business inflation loop
# and the measure = :foo refusal appear once; data/assumptions.toml is joined to a
# path once; cor is Pearson's; correlation thresholds are as at BASE; at most
# three bare refusals of load_assumptions are left; a commit message since BASE
# lists the removed assertions, at least as many entries as assertions are gone
# (the `isdefined` line which #117 deletes is not counted).
# helpers.jl holds each helper, `with` declares its `local b`, and `near` takes
# its tolerance and compares lengths.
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

helpers = nodoc(parsed("test/helpers.jl"))
for name in (:m, :sd, :rk, :said)
  any(!isempty(definitions(t, name)) for (_, t) in testfiles()) &&
    need(!isempty(definitions(helpers, name)), name, " is not in test/helpers.jl")
end
for d in definitions(helpers, :with)
  assigns = has(d, y -> y isa Expr && y.head === :(=) && y.args[1] === :b)
  need(!assigns || has(d, y -> y isa Expr && y.head === :local && has(y, z -> z === :b)), "with assigns b without `local b`")
end
for d in definitions(helpers, :near)
  sig = d.args[1]
  while sig.head !== :call; sig = sig.args[1]; end
  need(length(sig.args) >= 4 || (length(sig.args) == 3 && sig.args[2] isa Expr && sig.args[2].head === :parameters &&
                                  length(sig.args[2].args) >= 1), "near takes no tolerance of its own")
  need(!has(sig, y -> y isa Expr && y.head === :kw), "the tolerance of near is not explicit: it has a default")
  need(any(f -> has(d.args[2], y -> y === f), (:length, :size, :axes, :eachindex)), "near does not compare lengths")
end
# A loader: a function which calls load_assumptions and whose arguments, if any,
# all have defaults.
optional(a) = a isa Expr && (a.head === :kw || a.head === :parameters && all(optional, a.args))
function loader(d)
  s = d.args[1]
  while s isa Expr && s.head in (:where, :(::)); s = s.args[1]; end
  s isa Expr && s.head === :call && all(optional, s.args[2:end]) && has(d.args[2], y -> iscall(y, :load_assumptions))
end
loads(t) = count(loader, allnodes(t, x -> fname(x) !== nothing))
need(sum(loads(t) for (_, t) in testfiles()) == 1 && loads(helpers) == 1,
     "test/helpers.jl must hold the one loader of the assumptions")
for (what, p) in ("the change-and-reload block" => d -> has(d, y -> iscall(y, :print) && has(y.args[1], z -> z === :TOML)),
                  "the payment-pattern helper" => d -> has(d, y -> iscall(y, :cumprod)),
                  "the carried-inflation helper" => d -> has(d, y -> iscall(y, :sum) && has(y, z -> iscall(z, :prod))))
  need(any(p, allnodes(helpers, x -> fname(x) !== nothing)), what, " is not in test/helpers.jl")
end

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
                                                        occursin("cor", string(y.args[1]))), root)
    push!(out, (c.args[1], c.args[3]))
  end
  out
end
now_, then = thresholds("."), thresholds(tree(BASE))
for k in unique(then)
  need(count(==(k), now_) >= count(==(k), then), "a correlation threshold ", k, " of ", BASE, " is gone or changed")
end
keeps_assertions()
log_ = read(`git log $BASE..HEAD --format=%B`, String)
need(occursin(r"(?m)^Removed assertions:[ \t]*\n(?:[ \t]*\n)*[ \t]*- \S", log_),
     "no commit message since ", BASE, " has a line `Removed assertions:` with entries `- ...` under it")
entries, gone = length(collect(eachmatch(r"covered\s+by"i, log_))), assertions(tree(BASE)) - assertions(".")
need(entries >= max(1, gone), gone, " assertions are gone and ", entries, " are listed as `- ...: covered by ...`")
