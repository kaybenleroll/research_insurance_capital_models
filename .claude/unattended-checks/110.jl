# Proves #110: run_model fails when property is not the column link_years leaves
# in place; a test exercises the new guard helper; both docstrings say where the
# default reserves are read from; and the structure findings have comments.
# Names the builder must use: none (the guard helper may have any name). It must
# be a new function in src/ which run_model calls, used in a @test_throws or
# refusal(...) in test/, and the tests must fail when it refuses nothing. New
# `#` comments in src/run.jl must mention "risk" (F0012) and "function" or
# "run_model" (F0013); the block above reserve_columns changes.
include("kit.jl")
using CapitalModel
const M = CapitalModel
a = load_assumptions("data/assumptions.toml")
run_model(a; years = 50, seed = 1)
const W0 = Base.get_world_counter()
Core.eval(M, :(function simulate_losses(a::Assumptions; kw...)
  s = Base.invoke_in_world($W0, simulate_losses, a; kw...)
  Losses(reverse(s.classes), s.attritional[:, [2, 1]], s.large[:, [2, 1]], s.catastrophe[:, [2, 1]])
end))
for without in (String[], copy(M.RISKS))
  threw = try run_model(a; years = 50, seed = 1, without = without); false catch; true end
  need(threw, "run_model accepts losses with liability first (without = ", without, ")")
end

cand = intersect(new_functions(), union((called(d) for d in defs("src")[:run_model])...))
need(!isempty(cand), "run_model calls no new guard function which a test could exercise")
tested = testnodes(x -> ismacro(x, "@test_throws") || iscall(x, :refusal))
need(any(n -> any(x -> names_(x, n), tested), cand), "no test sees one of ", collect(cand), " raise")

for n in (:run_model, :simulation_range)
  need(occursin(r"data\s+directory|DATA_DIR|`data/?`|repository's\s+`?data"i, docstring(n)),
       "the docstring of ", n, " does not say the default reserves come from the repository's data directory")
end

c = new_comments("src/run.jl")
need(occursin(r"risk"i, c), "F0012: no new comment in src/run.jl says why the risks are wired by hand")
need(occursin(r"function|run_model"i, c), "F0013: no new comment in src/run.jl says why run_model stays one function")
# The lines attached above a function: its comment and docstring.
function above(root, name)
  for f in files(joinpath(root, "src"))
    l = readlines(f)
    i = findfirst(s -> startswith(s, "function $name("), l)
    i === nothing && continue
    j = i - 1
    while j >= 1 && !isempty(strip(l[j])); j -= 1; end
    return join(l[(j + 1):(i - 1)], "\n")
  end
  fail("no function ", name)
end
need(above(".", "reserve_columns") != above(tree(BASE), "reserve_columns"),
     "F0014: the comment on reserve_columns is as before")

# The test sees the guard refuse: with what it throws swallowed, a test must fail.
# A guard which also returns a value still returns it.
guards = [n for n in cand if any(x -> names_(x, n), tested)]
must_fail(instantiate(tree("HEAD")), """
import CapitalModel
const W0 = Base.get_world_counter()
for name in $(repr(guards))
  foreach(Base.delete_method, collect(methods(getglobal(CapitalModel, name))))
  Core.eval(CapitalModel, :(function \$name(a...; k...)
    try Base.invoke_in_world(\$W0, \$name, a...; k...) catch; nothing end
  end))
end
""", "the guard $(join(guards, ", ")) refuses nothing")
