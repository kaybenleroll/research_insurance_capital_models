# Proves #117: the five data-only testset names are gone, the four subjects of the
# run-summary testset are apart, the risk testsets are nested, the pinned figures
# say where they come from (naming README), y and t and isdefined are gone, a
# one-thread run fails naming the fix, and README states the requirement.
# A testset nested in one whose own body calls run_script or script_run is part of
# that script test, and may compare with capital_summary, fixed and the rest.
# Names the builder must use: none new (the figures themselves stay as written);
# the outer testset of test/runtests.jl must keep the name `CapitalModel`.
include("kit.jl")
include("testsets_ast.jl")
others = [(f, t) for (f, t) in testfiles() if basename(f) != "runtests.jl"]
all_ = [s for (_, t) in testfiles() for s in testsets(t)]
for n in ("Twenty years", "Gross TVaR", "Small cases", "any set of columns", "LogNormal")
  need(!any(s -> title(s) == n, all_), "a testset is still named \"", n, "\"")
end
script(s) = has(s, y -> y === :run_script || y === :script_run)
subjects = [:write_years, :capital_summary, :parse_link, :fixed]
uses(s) = [n for n in subjects if has(own_body(s), y -> iscall(y, n))]
# The testsets nested in a testset which itself runs a script.
within = [d for s in all_ if title(s) != "CapitalModel" && script(own_body(s)) for d in testsets(s) if d !== s]
in_script(s) = script(s) || any(d -> d === s, within)
for s in all_
  in_script(s) || title(s) == "CapitalModel" || need(length(uses(s)) <= 1, "testset \"", title(s), "\" tests ", uses(s), " together")
end
for n in subjects
  need(any(s -> !in_script(s) && uses(s) == [n], all_), "no testset of its own for ", n)
end
nested = count(s -> count(d -> !isempty(title(d)), direct(s.args[end])) >= 2, [s for (_, t) in others for s in testsets(t)])
need(nested >= 4, "only ", nested, " testsets are divided into named nested testsets; four risk testsets must be")

for figure in ("\"required_capital_var995\" => 109.4", "30.000, 3.000, 3.395")
  found = false
  for f in files("test")
    l = readlines(f)
    for i in findall(contains(figure), l)
      found = true
      need(any(s -> occursin(r"^\s*#.*README", s), l[max(1, i - 25):i]), "no comment naming README above ", figure)
    end
  end
  need(found, "the figure ", figure, " is gone from test/")
end

function globals(x, out = Symbol[])
  x isa Expr || return out
  if x.head === :(=)
    a = x.args[1]
    a isa Symbol ? push!(out, a) : (a isa Expr && a.head === :tuple && append!(out, filter(s -> s isa Symbol, a.args)))
  elseif x.head in (:toplevel, :const, :global, :block)
    foreach(a -> globals(a, out), x.args)
  end
  out
end
need(isempty(intersect(globals(nodoc(parsed("test/runtests.jl"))), [:y, :t])), "test/runtests.jl still has a global y or t")
need(isempty(testnodes(x -> iscall(x, :isdefined) && x.args[end] == QuoteNode(:CapitalModel))), "the isdefined line is still there")

old = Set(readlines(joinpath(tree(BASE), "README.md")))
new = join([s for s in readlines("README.md") if !(s in old)], "\n")
need(occursin(r"thread"i, new), "README.md does not say that the tests need more than one thread")
keeps_assertions()

r = suite(tree("HEAD"); threads = 1)
text = r.out * r.err
need(r.status != 0, "a one-thread run of the tests passes")
need(occursin("--threads=4", text) && occursin("just test", text), "a one-thread run does not name --threads=4 and just test")
m = match(r"(?m)^\s*CapitalModel\s*\|\s*(\d+)", text)
need(m !== nothing && parse(Int, m[1]) > 500, "a one-thread run does not run the other testsets")
