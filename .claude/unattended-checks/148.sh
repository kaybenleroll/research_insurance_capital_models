set -e
# #148: with no carry-over in reserve_columns (a method override) the testset must fail; unchanged it must
# pass. What must stay in src/: reserve_columns(a::Assumptions, gross::AbstractMatrix, f; ...) reading
# "economy.inflation.carry_over" from a.
if grep -nE '\.>= 0\) > 0\.98' test/*.jl; then echo "CHECK FAILED: the assertion which passes with no carry-over is still there"; exit 1; fi
. .claude/unattended-checks/audit_load.sh
julia --project=. --threads=4 -e "$(cat <<'JL'
const SCRIPTS = false
include_string(Main, read(".claude/unattended-checks/audit_run.jl", String))
const W = Base.get_world_counter()
@eval CapitalModel function reserve_columns(a::Assumptions, gross::AbstractMatrix, f; kw...)
  if haskey(ENV, "NOCARRY")
    a = deepcopy(a)
    a.entries["economy.inflation.carry_over"]["value"] = 0.0
  end
  Base.invoke_in_world($W, reserve_columns, a, gross, f; kw...)
end
t = "reserve risk in the model"
need(go(t)[2] == 0, "the testset fails on the unchanged source")
ENV["NOCARRY"] = "1"
need(go(t)[2] >= 1, "the testset still passes when carry-over has no effect")
JL
)"
