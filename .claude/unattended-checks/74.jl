# Proves: --table refuses --years and --seed; model_rows takes CapitalModel.RISKS; outputs unchanged.
# Names the builder must use: none.
include("ast.jl")
include("old.jl")
include("units.jl")
include("sandbox.jl")
cp("test", joinpath(OLD, "test"); force = true)
Base.set_active_project(joinpath(OLD, "Project.toml"))
onold = load(OLD)
es = top(joinpath(OLD, "test", "runtests.jl"))
new = [x for x in es if istest(x) && !(clean(x) in BEFORE)]
setup = [x for x in es if !istest(x)]
u = filter(x -> mentions(x, "compare_links") || mentions(x, "--table"), new)
isempty(u) && error("#74: no new testset for compare_links.jl")
any(x -> !passes(onold, [x], setup; root = OLD), u) || error("#74: the new tests pass on the old script")
Base.set_active_project(joinpath(pwd(), "Project.toml"))
for args in (["--table", "--years", "10"], ["--years", "10", "--table"], ["--table", "--seed", "3"], ["--seed", "3", "--table"])
  err = IOBuffer()
  p = run(pipeline(ignorestatus(`$(Base.julia_cmd()) --project=. scripts/compare_links.jl $args`), stdout = devnull, stderr = err))
  m = String(take!(err))
  p.exitcode == 2 || error("#74: ", args, " exits ", p.exitcode, ", not 2")
  i = findfirst("usage:", m)
  i !== nothing && occursin("--table", m[1:first(i)-1]) || error("#74: need a message naming --table, then the usage: ", m)
end
rows = defs("scripts")[:model_rows]
s = nodoc(parsed("scripts/compare_links.jl"))
m = Any[]
walk(x -> fname(x) === :model_rows && push!(m, x), s)
has(only(m), x -> x === :RISKS || (x isa QuoteNode && x.value === :RISKS)) || error("#74: model_rows does not use CapitalModel.RISKS")
has(s, x -> x == "operational") && error("#74: the script still lists the risks")
include("same.jl")
