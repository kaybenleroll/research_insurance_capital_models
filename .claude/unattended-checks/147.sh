set -e
# #147: tests only. New testset titles the builder must use:
#   "zero loss parameters give zero losses, or the mean at zero cv"
#     (attritional.mean, attritional.cv and large.frequency, each for property and liability)
#   "a triangle with some columns without scatter bootstraps to finite reserves"
#   "gamma_draw returns 0 for a negative mean and the mean for zero variance"
# Each is run against a method override spoilt by MUT, where it must fail. What must stay in src/ for
# the overrides: the loss parameters are read by num(a, id); gamma_draw(rng, mean::Float64, var::Float64);
# bootstrap_setup(t::Triangle) returning n, s2 and pool.
. .claude/unattended-checks/audit_load.sh
julia --project=. --threads=4 -e "$(cat <<'JL'
const SCRIPTS = false
include_string(Main, read(".claude/unattended-checks/audit_run.jl", String))
const W = Base.get_world_counter()
# A zero loss parameter named by MUT is read as 0.5.
@eval CapitalModel function num(a::Assumptions, id::AbstractString)
  v = Base.invoke_in_world($W, num, a, id)::Float64
  v == 0 && id == "loss." * get(ENV, "MUT", "") ? 0.5 : v
end
# "neg" returns a negative mean as it is; "var" returns 0 for zero variance.
@eval CapitalModel function gamma_draw(rng, mean::Float64, var::Float64)
  mu = get(ENV, "MUT", "")
  if !(mean > 0 && var > 0)
    mu == "neg" && mean <= 0 && return mean
    mu == "var" && var <= 0 && return 0.0
  end
  Base.invoke_in_world($W, gamma_draw, rng, mean, var)::Float64
end
# "s2": a column without scatter is not skipped, so its 0/0 residuals make the whole pool NaN.
@eval CapitalModel function bootstrap_setup(t::Triangle)
  b = Base.invoke_in_world($W, bootstrap_setup, t)
  get(ENV, "MUT", "") == "s2" && any(k -> !(b.s2[k] > 0), 1:(b.n - 2)) ?
    merge(b, (pool = fill(NaN, length(b.pool)),)) : b
end
z = "zero loss parameters give zero losses, or the mean at zero cv"
s = "a triangle with some columns without scatter bootstraps to finite reserves"
g = "gamma_draw returns 0 for a negative mean and the mean for zero variance"
need(go(z, s, g)[2] == 0, "the new testsets fail on the unchanged source")
mutants = [["$c.$k" => z for c in ("property", "liability") for k in ("attritional.mean", "attritional.cv", "large.frequency")];
           "s2" => s; "neg" => g; "var" => g]
missed = String[]
for (m, t) in mutants
  ENV["MUT"] = m
  go(t)[2] >= 1 || push!(missed, m)
end
need(isempty(missed), "these spoilt sources still pass: ", missed)
JL
)"
