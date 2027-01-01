module CapitalModel

# The export list is kept narrow on purpose, as earlier plans for this package
# decided. The scripts also call internal names, qualified as
# `CapitalModel.parse_link` and the like (parse_link, assumed_link, link_spec,
# check_without, load_run_data, capital_summary, net_premiums, fixed, RISKS,
# CONFIDENCE, DATA_DIR): they are helpers of the scripts, not an interface
# promised to other users, and the qualified name shows where each comes from.
export Years, read_years, value_at_risk, tail_value_at_risk, allocate_tvar,
  required_capital, allocated_capital, var_band, allocate_var, allocated_var_capital,
  Layer, recovery,
  Independent, GaussianLink, TLink, Comonotone, Countermonotone,
  link_scores, link_years,
  Assumptions, load_assumptions, loss_ratios, Losses, simulate_losses,
  run_model, write_years, inflation_factors, value_payments,
  seed_range, simulation_range,
  Triangle, read_triangle, chain_ladder, mack_errors, merz_wuthrich_errors,
  one_year_result, load_reserves, simulate_reserve, simulate_ultimate

using Random: Xoshiro, randn, rand
using SHA: sha256
using TOML
using Distributions: LogNormal, Normal, Poisson, TDist, mean, quantile

include("years.jl")
include("measures.jl")
include("reinsurance.jl")
include("random.jl")
include("links.jl")
include("assumptions.jl")

# ---------------------------------------------------------------------------
# Splitting a run over tasks
# ---------------------------------------------------------------------------

# Run `fill!(rows)` over 1:n in `ntasks` tasks of consecutive rows, and wait
# for them all: task k takes rows div(n (k - 1), ntasks) + 1 to div(n k, ntasks),
# so every row goes to exactly one task, and a task may get none. The one
# place that spawns tasks, and the one check of `ntasks`: the simulations that
# call it leave the check to it.
function in_tasks(fill!::Function, n::Integer, ntasks::Integer)
  ntasks >= 1 || throw(ArgumentError("ntasks must be at least 1, got $ntasks"))
  bounds = [div(n * k, ntasks) for k in 0:ntasks]
  tasks = [Threads.@spawn fill!((bounds[k] + 1):bounds[k + 1]) for k in 1:ntasks]
  foreach(wait, tasks)
  nothing
end

include("losses.jl")
include("inflation.jl")
include("Reserving.jl")
include("reserves_in_model.jl")
include("market_risk.jl")
include("reinsurer_default.jl")
include("operational_risk.jl")
include("run.jl")
include("output.jl")
include("simulation_error.jl")
include("precompile.jl")

end
