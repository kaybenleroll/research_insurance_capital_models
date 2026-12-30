# Proves #109: non-finite cells, repeated classes and impossible premiums are
# refused; an equal reinsurance premium and negative losses are accepted; and the
# tests fail when any of that, or `fixed` on non-finite values, is undone.
# `109.jl` checks behaviour, read_years and the premiums; `109.jl more` the rest.
# `109.jl` also watches the tests' calls of read_years, load_assumptions and fixed:
# each case the criteria list must be made, one by one. The messages must be
# checked too (the file; line and column of a cell; the id of a premium): the
# testsets are run again with each part spoilt.
# Names the builder must use: read_years, load_assumptions, fixed (as before).
include("kit.jl")
include("testsets_ast.jl")
using CapitalModel
root = instantiate(tree("HEAD"))
if isempty(ARGS)
  csv(g, n) = "year,a_gross,a_net\n1,5,4\n2,$g,$n\n"
  for v in ("NaN", "Inf", "-Inf"), (col, name) in ((2, "a_gross"), (3, "a_net"))
    p = written(col == 2 ? csv(v, 4) : csv(4, v))
    m = msg(() -> read_years(p))
    need(m !== nothing && occursin(p, m) && occursin(r"line 3\b", m) && (occursin("column $col", m) || occursin(name, m)),
         v, " in column ", col, ": not refused naming file, line and column: ", m)
  end
  need(read_years(written(csv(-5, -4))).net[2, 1] == -4, "negative losses are no longer read")
  p = written("year,a_gross,a_net,a_gross,a_net\n1,5,4,5,4\n")
  m = msg(() -> read_years(p))
  need(m !== nothing && occursin(p, m), "a repeated class name is accepted")

  function premiums(changes...)
    t = TOML.parsefile("data/assumptions.toml")
    for (id, v) in changes
      only(filter(e -> e["id"] == id, t["assumption"]))["value"] = v
    end
    p = tempname()
    open(io -> TOML.print(io, t), p, "w")
    p
  end
  function refused(ids, changes...)
    p = premiums(changes...)
    m = msg(() -> load_assumptions(p))
    need(m !== nothing && occursin(p, m) && any(i -> occursin(i, m), ids),
         changes, ": not refused naming the file and id: ", m)
  end
  refused(["premium.property.gross"], "premium.property.gross" => 0, "reinsurance.property.premium" => 0)
  refused(["premium.liability.gross"], "premium.liability.gross" => 0)
  refused(["reinsurance.property.premium", "premium.property.gross"], "reinsurance.property.premium" => 60)
  load_assumptions(premiums("reinsurance.property.premium" => 55.4))
  for (x, s) in (Inf => "Inf", -Inf => "-Inf", NaN => "NaN")
    need(CapitalModel.fixed(x, 3) == s, "fixed(", x, ", 3) changed")
  end

  watch = raw"""
function read_years_w_(p)
  what = String[]
  try
    l = [strip.(split(s, ',')) for s in eachline(p) if !isempty(strip(s))]
    allunique(l[1]) || push!(what, "a repeated class")
    v = [x for r in l[2:end] for x in (tryparse(Float64, c) for c in r[2:end]) if x !== nothing]
    any(isnan, v) && push!(what, "NaN")
    any(==(Inf), v) && push!(what, "Inf")
    any(==(-Inf), v) && push!(what, "-Inf")
    any(x -> isfinite(x) && x < 0, v) && push!(what, "negative")
  catch
  end
  outcome_("read_years|" * join(what, "&"), () -> CapitalModel.read_years(p); path = String(p))
end
function load_assumptions_w_(p)
  what = String[]
  try
    e = Dict(x["id"] => get(x, "value", nothing) for x in TOML.parsefile(p)["assumption"])
    g, l, r = e["premium.property.gross"], e["premium.liability.gross"], e["reinsurance.property.premium"]
    g <= 0 && push!(what, "property gross premium 0")
    l <= 0 && push!(what, "liability gross premium 0")
    g > 0 && r > g && push!(what, "reinsurance premium above gross")
    g > 0 && r == g && push!(what, "reinsurance premium equal to gross")
  catch
  end
  outcome_("load_assumptions|" * join(what, "&"), () -> CapitalModel.load_assumptions(p); path = String(p))
end
fixed_w_(x, d) = (isfinite(x) || note_("fixed|", x); CapitalModel.fixed(x, d))
"""
  seen = watched(watch, :read_years, :load_assumptions, :fixed)
  made(f, case, outcome) = any(s -> (p = split(s, '|'); length(p) == 3 && p[1] == f && case in split(p[2], '&') && startswith(p[3], outcome)), seen)
  for case in ("NaN", "Inf", "-Inf", "a repeated class")
    need(made("read_years", case, "err named"), "no test sees read_years refuse ", case, " with an error naming the file")
  end
  need(made("read_years", "negative", "ok"), "no test sees read_years accept negative losses")
  for case in ("property gross premium 0", "liability gross premium 0", "reinsurance premium above gross")
    need(made("load_assumptions", case, "err named"), "no test sees load_assumptions refuse a ", case, " naming the file")
  end
  need(made("load_assumptions", "reinsurance premium equal to gross", "ok"),
       "no test sees a reinsurance premium equal to the gross premium accepted")
  for x in ("Inf", "-Inf", "NaN")
    need("fixed|$x" in seen, "no test calls fixed with ", x)
  end
  wrap = raw"""
function years_faults_(p)
  what = String[]
  try
    l = [strip.(split(s, ',')) for s in eachline(p) if !isempty(strip(s))]
    allunique(l[1]) || push!(what, "a repeated class")
    v = [x for r in l[2:end] for x in (tryparse(Float64, c) for c in r[2:end]) if x !== nothing]
    any(isnan, v) && push!(what, "NaN")
    any(==(Inf), v) && push!(what, "Inf")
    any(==(-Inf), v) && push!(what, "-Inf")
    any(x -> isfinite(x) && x < 0, v) && push!(what, "negative")
  catch
  end
  what
end
function premium_faults_(p)
  what = String[]
  try
    e = Dict(x["id"] => get(x, "value", nothing) for x in TOML.parsefile(p)["assumption"])
    g, l, r = e["premium.property.gross"], e["premium.liability.gross"], e["reinsurance.property.premium"]
    g <= 0 && push!(what, "property gross premium 0")
    l <= 0 && push!(what, "liability gross premium 0")
    g > 0 && r > g && push!(what, "reinsurance premium above gross")
    g > 0 && r == g && push!(what, "reinsurance premium equal to gross")
  catch
  end
  what
end
function read_years_w_(p)
  spoil_(() -> CapitalModel.read_years(p), years_faults_(p), function (aspect, m)
    aspect == "file" && return replace(m, String(p) => "?")
    aspect == "line" && return replace(m, r"line \d+" => "line ?")
    for l in eachline(p), (j, name) in enumerate(strip.(split(l, ',')))
      j > 1 && endswith(name, r"_gross|_net") && (m = replace(m, "column $j" => "column ?", name => "?"))
    end
    m
  end)
end
function load_assumptions_w_(p)
  spoil_(() -> CapitalModel.load_assumptions(p), premium_faults_(p), (aspect, m) -> aspect == "file" ?
         replace(m, String(p) => "?") : replace(m, "premium.property.gross" => "?", "premium.liability.gross" => "?",
                                                "reinsurance.property.premium" => "?"))
end
"""
  cases = [(c, a, "that read_years' error for " * c * " names the " * a)
           for c in ("NaN", "Inf", "-Inf") for a in ("file", "line", "column")]
  push!(cases, ("a repeated class", "file", "that read_years' error for a repeated class names the file"))
  append!(cases, [(c, a, "that the error for a " * c * " names the " * a) for a in ("file", "id")
                  for c in ("property gross premium 0", "liability gross premium 0", "reinsurance premium above gross")])
  spoilt([:read_years, :load_assumptions], wrap, cases)
  push!(PASSED, root)      # the watched run has just passed them

  must_fail(root, base_defs("src/years.jl", :read_years), "read_years is as before")
  must_fail(root, base_defs("src/assumptions.jl", :load_assumptions, :check_entry, :check_value, :check_complete, :assumption_list) *
                  base_defs("src/operational_risk.jl", :check_operational), "the premium check is removed")
else
  must_fail(root, """
import CapitalModel
const W0 = Base.get_world_counter()
Core.eval(CapitalModel, :(fixed(x::Real, digits::Integer) =
  isfinite(x) ? Base.invoke_in_world(\$W0, fixed, x, digits) : "?"))
""", "`fixed` mangles non-finite values")
  must_fail(root, """
import CapitalModel
const W0 = Base.get_world_counter()
Core.eval(CapitalModel, :(function read_years(path::AbstractString)
  y = Base.invoke_in_world(\$W0, read_years, path)
  any(<(0), y.net) && throw(ArgumentError("negative"))
  y
end))
""", "read_years refuses negative losses")
end
