# Operational risk: the cost and number of operational failures.

# ---------------------------------------------------------------------------
# Operational risk (docs/capital-models.md section 6.7)
# ---------------------------------------------------------------------------

# Throw an ArgumentError unless the operational costs can set a lognormal:
# a typical cost above 0 and a severe cost above it.
function check_operational(a::Assumptions; source = "assumptions")
  t = num(a, "operational.typical_cost")
  v = num(a, "operational.severe_cost")
  t > 0 || throw(ArgumentError("$source: operational.typical_cost must be above 0, got $t"))
  v > t || throw(ArgumentError("$source: operational.severe_cost ($v) must be above operational.typical_cost ($t)"))
  nothing
end

"""
    operational_cost(a) -> LogNormal

The cost of one operational failure: lognormal, with half of the costs below
`operational.typical_cost` (its median) and one in twenty above
`operational.severe_cost` (its 95th percentile).
"""
function operational_cost(a::Assumptions)
  check_operational(a)
  t = num(a, "operational.typical_cost")
  v = num(a, "operational.severe_cost")
  LogNormal(log(t), (log(v) - log(t)) / quantile(Normal(), 0.95))
end

# The generator for one (seed, simulated year) of operational failures.
operational_rng(seed, year) =
  keyed_rng("CapitalModel.operational seed=$(seed) year=$(year)")

"""
    operational_losses(a, catastrophe; seed, ntasks = Threads.nthreads()) -> Vector{Float64}

Each year's operational loss: a Poisson number of failures with mean
`operational.frequency`, times `operational.catastrophe_multiplier` in a year
whose catastrophe loss `catastrophe[i]` is above 0, each with a cost drawn from
`operational_cost`. Each (seed, simulated year) has its own generator, so the
result does not depend on the link, on inflation or on `ntasks`.
"""
function operational_losses(a::Assumptions, catastrophe::AbstractVector{<:Real}; seed::Integer,
                            ntasks::Integer = Threads.nthreads())::Vector{Float64}
  ntasks >= 1 || throw(ArgumentError("ntasks must be at least 1, got $ntasks"))
  n = length(catastrophe)
  lambda = num(a, "operational.frequency")
  calm = Poisson(lambda)
  strained = Poisson(lambda * num(a, "operational.catastrophe_multiplier"))
  cost = operational_cost(a)
  out = zeros(n)
  function fill_rows!(rows)
    for i in rows
      out[i] = compound(operational_rng(seed, i), catastrophe[i] > 0 ? strained : calm, cost)
    end
  end
  in_tasks(fill_rows!, n, ntasks)
  out
end
