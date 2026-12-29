# Proves #109: non-finite cells, repeated classes and impossible premiums are
# refused; an equal reinsurance premium and negative losses are accepted; and the
# tests fail when any of that, or `fixed` on non-finite values, is undone.
# `109.jl` checks behaviour, read_years and the premiums; `109.jl more` the rest.
# Names the builder must use: read_years, load_assumptions, fixed (as before).
include("kit.jl")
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
