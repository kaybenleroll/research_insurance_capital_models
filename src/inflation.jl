# Shared claims inflation: each simulated year's inflation factor.

# ---------------------------------------------------------------------------
# Shared claims inflation (docs/capital-models.md section 9.7)
# ---------------------------------------------------------------------------

# The generator for one (seed, simulated year) of the inflation surprise.
inflation_rng(seed, year) =
  keyed_rng("CapitalModel.inflation_factors seed=$(seed) year=$(year)")

"""
    inflation_factors(a; years, seed, ntasks = Threads.nthreads()) -> Vector{Float64}

One claims inflation factor per simulated year: lognormal with mean 1 and
coefficient of variation `economy.inflation.cv`. `run_model` takes `f[i] - 1` as row `i`'s surprise and carries it on, at
`economy.inflation.carry_over` times the year before, into the later years
in which each class's claims are paid, by that class's payment pattern: it
multiplies property's attritional and large losses, and liability's losses,
by the resulting factor, not by `f[i]` itself (see `run_model`). Each (seed, simulated year) has its own generator, built
from the SHA-256 of a text key, so the result does not depend on `ntasks` or on
the number of threads, and a shorter run is the start of a longer one.
"""
function inflation_factors(a::Assumptions; years::Integer, seed::Integer,
                           ntasks::Integer = Threads.nthreads())::Vector{Float64}
  years >= 0 || throw(ArgumentError("years must be at least 0, got $years"))
  ntasks >= 1 || throw(ArgumentError("ntasks must be at least 1, got $ntasks"))
  d = lognormal(1.0, num(a, "economy.inflation.cv"))
  f = Vector{Float64}(undef, years)
  function fill_rows!(rows)
    for i in rows
      f[i] = rand(inflation_rng(seed, i), d)
    end
  end
  in_tasks(fill_rows!, years, ntasks)
  f
end
