set -e
# #149: in test/helpers.jl, column(y, name) and same_columns(off, on): true when every column of `off` equals
# the column of that name in `on`, gross and net. The four risk testsets call same_columns and share a
# one-task-or-seven helper there.
for p in 'enumerate\(off\.classes\)' '^ *col\(' 'rates\(last_year\)|only\(filter\(|b\.entries\[' \
    'findfirst\(==\(.*classes' 'sum\(x\) / length\(x\)'; do
  if grep -nE "$p" test/testsets.jl; then echo "CHECK FAILED: still there: $p"; exit 1; fi
done
. .claude/unattended-checks/audit_load.sh
julia --project=. --threads=4 -e "$(cat <<'JL'
const SCRIPTS = false
import CapitalModel
# MUT = "<risk> gross" or "<risk> net" spoils that half of the run without the risk; "tasks" the seven-task run.
function run_model(a; kw...)
  y = CapitalModel.run_model(a; kw...)
  mu = get(ENV, "MUT", "")
  w = get(kw, :without, nothing)
  seven = mu == "tasks" && get(kw, :ntasks, 0) == 7
  (seven || w !== nothing && length(w) == 1 && mu == "$(w[1]) gross") && (y.gross .+= 1)
  (seven || w !== nothing && length(w) == 1 && mu == "$(w[1]) net") && (y.net .+= 1)
  y
end
include_string(Main, read(".claude/unattended-checks/audit_run.jl", String))
walk(f, x) = (f(x); x isa Expr && foreach(a -> walk(f, a), x.args))
count_(x, p) = (n = Ref(0); walk(y -> p(y) && (n[] += 1), x); n[])
now_ = Dict(title(x) => x for x in SETS)
old = Dict(title(x) => x for x in parsed("testsets.jl", read(`git -c 'safe.directory=*' show c8c3ed2:test/testsets.jl`, String)) if isset(x))
tasked(x) = x isa Expr && x.head === :call && x.args[1] === :run_model && occursin("ntasks", string(x))
for t in ("reserve risk in the model", "market risk", "reinsurer default", "operational risk")
  need(count_(now_[t], tasked) == 0, t, " still writes the one-task-or-seven comparison itself")
  need(count_(now_[t], x -> x isa Expr && x.head === :call && x.args[1] === :same_columns) >= 1, t, " does not call same_columns")
end
need(count_(Meta.parseall(read("helpers.jl", String)), tasked) >= 1, "test/helpers.jl has no one-task-or-seven helper")
# No assertion dropped outside the script testsets: @test lines per testset, refusals aside.
plain(x) = x isa Expr && x.head === :macrocall && x.args[1] === Symbol("@test") && !occursin("refusal", string(x))
for (t, x) in old
  occursin(r"script_run|run_script", string(x)) && continue
  need(haskey(now_, t) && count_(now_[t], plain) >= count_(x, plain), "fewer assertions in: ", t)
end
two(g, n) = CapitalModel.Years(["q", "p"], [0.0 g], [0.0 n])
off = CapitalModel.Years(["p"], fill(1.0, 1, 1), fill(2.0, 1, 1))
need(isdefined(Main, :column) && column(two(1.0, 2.0), "p") == 2, "test/helpers.jl has no column(y, name)")
need(isdefined(Main, :same_columns) && same_columns(off, two(1.0, 2.0)) && !same_columns(off, two(9.0, 2.0)) &&
     !same_columns(off, two(1.0, 9.0)), "same_columns(off, on) does not compare gross and net by column name")
risks = ["reserve" => "reserve risk in the model", "market" => "market risk",
         "default" => "reinsurer default", "operational" => "operational risk"]
need(go(last.(risks)..., "rand_chisq", "at a yield above expected inflation", "default and market_reserves columns",
        "reserve columns follow their own links", "reserves passed to run_model", "restate needs rates",
        "check_entry returns", "load_assumptions reports the first fault", "CONFIDENCE is 0.995")[2] == 0,
     "a touched testset fails")
for (risk, t) in risks, mu in ("$risk gross", "$risk net", "tasks")
  ENV["MUT"] = mu
  need(go(t)[2] >= 1, "'", t, "' still passes with this spoilt: ", mu)
end
JL
)"
