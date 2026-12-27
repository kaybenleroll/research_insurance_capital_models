# Proves: new testsets run the three scripts and fail when a script's exit status or output is broken.
# Names the builder must use: none.
include("ast.jl")
include("old.jl")
include("units.jl")
const BEFORE = Set(clean(x) for x in top(joinpath(OLD, "test", "runtests.jl")) if istest(x))
es = top("test/runtests.jl")
new = [x for x in es if istest(x) && !(clean(x) in BEFORE)]
setup = [x for x in es if !istest(x)]
for s in ("run_model", "compare_links", "reserve_risk")
  any(x -> mentions(x, s), [new; setup]) || error("#83: no new testset runs ", s)
end
copy = mktempdir()
for p in ("Project.toml", "Manifest.toml", "src", "scripts", "data", "test")
  cp(p, joinpath(copy, p))
end
Base.set_active_project(joinpath(copy, "Project.toml"))
es = top(joinpath(copy, "test", "runtests.jl"))
new = [x for x in es if istest(x) && !(clean(x) in BEFORE)]
setup = [x for x in es if !istest(x)]
function passes(units)
  t = Module(:Sandbox)
  redirect_stdio(stdout = devnull, stderr = devnull) do
    Core.eval(t, :(const CapitalModel = $(Base.require(Main, :CapitalModel))))
    for d in setup; try Core.eval(t, setup_(d)) catch end end
    for u in units
      try Core.eval(t, u) catch; return false end
    end
    true
  end
end
passes(new) || error("#83: the new testsets fail on their own")
isempty(readchomp(`git status --porcelain`)) && !ispath("out") || error("#83: the tests wrote into the repository")
hashes = raw"""
let i = findfirst(==("--out"), ARGS)
  if i !== nothing
    p = joinpath(ARGS[i + 1], "run.toml"); t = TOML.parsefile(p)
    for k in collect(keys(t)); endswith(k, "_sha256") && (t[k] = "0"^64); end
    open(io -> TOML.print(io, t), p, "w")
  end
end
"""
nokey = replace(hashes, """for k in collect(keys(t)); endswith(k, "_sha256") && (t[k] = "0"^64); end""" => """delete!(t, "seed")""")
nocsv = """
let i = findfirst(==("--out"), ARGS)
  i === nothing || rm(joinpath(ARGS[i + 1], "years.csv"); force = true)
end
"""
muts = Any[]
for s in ("run_model", "compare_links", "reserve_risk")
  push!(muts, (s, "a usage error exits 1", x -> replace(x, "exit(2)" => "exit(1)")))
  push!(muts, (s, "exit status 3", x -> x * "\nexit(3)\n"))
end
push!(muts, ("run_model", "one more output line", x -> x * "\nprintln(\"extra 1\")\n"))
push!(muts, ("reserve_risk", "one more output row", x -> x * "\nprintln(\"a,b,1,1,1,1,1\")\n"))
push!(muts, ("compare_links", "one more row with --table", x -> x * "\n\"--table\" in ARGS && println(\"a,b,1,1,1,1,1\")\n"))
push!(muts, ("compare_links", "one more row without --table", x -> x * "\n\"--table\" in ARGS || println(\"a,b,1,1,1,1,1\")\n"))
push!(muts, ("run_model", "wrong hashes in run.toml", x -> x * "\n" * hashes))
push!(muts, ("run_model", "no seed in run.toml", x -> x * "\n" * nokey))
push!(muts, ("run_model", "no years.csv", x -> x * "\n" * nocsv))
for (s, what, m) in muts
  p = joinpath(copy, "scripts", s * ".jl")
  orig = read(p, String)
  write(p, m(orig))
  order = sort(new; by = x -> !mentions(x, s))
  passes(order) && error("#83: the tests still pass with scripts/", s, ".jl changed: ", what)
  write(p, orig)
end
