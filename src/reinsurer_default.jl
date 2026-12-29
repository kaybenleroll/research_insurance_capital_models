# Reinsurer default: losses when the reinsurer fails to pay its recoveries.

# ---------------------------------------------------------------------------
# Reinsurer default (docs/capital-models.md section 6.6)
# ---------------------------------------------------------------------------

# The generator for one (seed, simulated year) of the reinsurer's failure.
default_rng(seed, year) =
  keyed_rng("CapitalModel.reinsurer_default seed=$(seed) year=$(year)")

"""
    default_losses(a, catastrophe, recoveries; seed, ntasks = Threads.nthreads()) -> Vector{Float64}

The part of each year's recovery that is never collected. There is one
reinsurer. It fails in year i with probability `credit.default_probability`,
or `credit.default_probability_stressed` if `catastrophe[i]` is at least the
point at which the cover is exhausted (`reinsurance.property.retention` plus
`reinsurance.property.limit`, 70). In a year in which it fails,
`credit.loss_given_default` of that year's recovery `recoveries[i]` is lost;
otherwise nothing is. Recoveries on past storms are taken as collected. Each
(seed, simulated year) has its own generator, drawn whatever the recovery, so
the failures do not depend on the link, on inflation or on `ntasks`.
"""
function default_losses(a::Assumptions, catastrophe::AbstractVector{<:Real},
                        recoveries::AbstractVector{<:Real}; seed::Integer,
                        ntasks::Integer = Threads.nthreads())::Vector{Float64}
  n = length(catastrophe)
  length(recoveries) == n ||
    throw(ArgumentError("need one recovery per year ($n), got $(length(recoveries))"))
  ntasks >= 1 || throw(ArgumentError("ntasks must be at least 1, got $ntasks"))
  p = num(a, "credit.default_probability")
  ps = num(a, "credit.default_probability_stressed")
  lgd = num(a, "credit.loss_given_default")
  exhausted = num(a, "reinsurance.property.retention") + num(a, "reinsurance.property.limit")
  out = zeros(n)
  function fill_rows!(rows)
    for i in rows
      failed = rand(default_rng(seed, i)) < (catastrophe[i] >= exhausted ? ps : p)
      out[i] = failed ? lgd * recoveries[i] : 0.0
    end
  end
  in_tasks(fill_rows!, n, ntasks)
  out
end
