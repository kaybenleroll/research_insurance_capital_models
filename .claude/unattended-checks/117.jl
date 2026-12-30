# Proves #117: the five data-only testset names are gone, each of the four
# subjects of the run-summary testset has a testset of its own and no testset
# tests more than two of them, each of the four risk testsets (found by what it
# calls) is divided into named nested testsets, the pinned figures
# say where they come from (naming README) and when they change, none of them
# changed, the fixtures have longer names at the top of runtests.jl, the thread
# assertion has a new comment, y and t and isdefined are gone, a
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
  in_script(s) || title(s) == "CapitalModel" || need(length(uses(s)) <= 2, "testset \"", title(s), "\" tests ", uses(s), " together")
end
for n in subjects
  need(any(s -> !in_script(s) && uses(s) == [n], all_), "no testset of its own for ", n)
end
# Each of the four risk testsets, found by what it calls, whatever its name. A
# testset which makes the telling call of two of them (a wrapper) is neither.
telling = [:merz_wuthrich_errors, :bond_loss, :default_losses, :operational_cost]
calls(s, n) = has(s, y -> iscall(y, n))
about(s, k) = calls(s, k) && !any(o -> o !== k && calls(s, o), telling) &&
  (k !== :merz_wuthrich_errors || calls(s, :run_model)) &&
  (k !== :default_losses || !(calls(s, :yield_changes) || calls(s, :operational_losses)))
asserts(x) = length(allnodes(x, istestmacro))
function divided(s)
  named = [d for d in direct(s.args[end]) if !isempty(title(d)) && asserts(d) > 0]
  length(named) >= 2 && 2 * sum(asserts, named) >= asserts(s)
end
for (what, k) in ("reserve risk in the model" => :merz_wuthrich_errors, "market risk" => :bond_loss,
                  "reinsurer default" => :default_losses, "operational risk" => :operational_cost)
  need(any(s -> title(s) != "CapitalModel" && about(s, k) && divided(s), [s for (_, t) in others for s in testsets(t)]),
       "the testset of ", what, " (it calls ", k, ") is not divided into at least two named nested testsets ",
       "which hold at least half of its assertions")
end

figures = Any["30.000, 3.000, 3.395", "69.995, 9.512, 14.578"]
for l in eachline(joinpath(tree(BASE), "test", "testsets.jl"))
  m = match(r"\"(required_capital|allocated_tvar995)_[a-z0-9_]+\" => -?[0-9.]+", l)
  m === nothing || push!(figures, m.match)
end
all_text = join([read(f, String) for f in files("test")], "\n")
for figure in figures
  need(occursin(figure, all_text), "the pinned figure ", figure, " is gone or changed")
end
for figure in ("\"required_capital_var995\" => 109.4", "30.000, 3.000, 3.395", "69.995, 9.512, 14.578")
  for f in files("test")
    l = readlines(f)
    for i in findall(contains(figure), l)
      # the comment blocks (runs of comment lines) above the figure
      blocks = split(join([occursin(r"^\s*#", s) ? strip(s) : "\n" for s in l[max(1, i - 25):i]], " "), "\n")
      need(any(b -> occursin("README", b) && occursin(r"chang|updat"i, b), blocks),
           "no comment above ", figure, " names README and says when the figures change")
    end
  end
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
names_at_top = globals(nodoc(parsed("test/runtests.jl")))
need(isempty(intersect(names_at_top, [:y, :t])), "test/runtests.jl still has a global y or t")
need(count(n -> length(string(n)) >= 3, names_at_top) >= 2,
     "the two fixtures are not defined with descriptive names at the top of test/runtests.jl")
l = readlines("test/runtests.jl")
i = findfirst(contains("nthreads"), l)
need(i !== nothing, "test/runtests.jl no longer asserts the threads")
old_comments = Set(comments(joinpath(tree(BASE), "test", "runtests.jl")))
need(any(s -> startswith(strip(s), "#") && !(strip(s) in old_comments), l[max(1, i - 6):i]),
     "no comment says why the tests need more than one thread")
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
