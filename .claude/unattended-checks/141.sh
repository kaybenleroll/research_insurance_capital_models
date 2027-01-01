set -e
# #141: name the builder must use: check_level_and_count(p, n) in src/measures.jl.
# The value_at_risk docstring is reworded so that the first count is 1.
n=$(grep -c 'must lie strictly between 0 and 1' src/measures.jl) || true
k=$(grep -c 'need at least one value' src/measures.jl) || true
[ "$n $k" = "1 1" ] || { echo "CHECK FAILED: counts $n $k, want 1 1"; exit 1; }
. .claude/unattended-checks/audit_load.sh
julia --project=. -e "$(cat <<'JL'
using CapitalModel
msg(f) = try f(); "ok" catch e; e isa ArgumentError ? e.msg : sprint(showerror, e) end
p1, none = "p must lie strictly between 0 and 1, got 1", "need at least one value"
for (f, want) in ((() -> value_at_risk([1.0], 1), p1), (() -> value_at_risk(Float64[], 1), p1),
    (() -> value_at_risk(Float64[], 0.5), none), (() -> tail_value_at_risk([1.0], 1), p1),
    (() -> tail_value_at_risk(Float64[], 1), p1), (() -> tail_value_at_risk(Float64[], 0.5), none),
    (() -> var_band(5, 1), p1), (() -> var_band(0, 1), p1), (() -> var_band(0, 0.5), none))
  msg(f) == want || error("CHECK FAILED: got ", msg(f), ", want ", want)
end
isdefined(CapitalModel, :check_level_and_count) || error("CHECK FAILED: no check_level_and_count")
foreach(Base.delete_method, methods(CapitalModel.check_level_and_count))  # whatever signature it was given
Core.eval(CapitalModel, :(check_level_and_count(x...) = error("one place")))
for f in (() -> value_at_risk([1.0], 0.5), () -> tail_value_at_risk([1.0], 0.5), () -> var_band(5, 0.5))
  msg(f) == "one place" || error("CHECK FAILED: a measure does not use check_level_and_count")
end
JL
)"
