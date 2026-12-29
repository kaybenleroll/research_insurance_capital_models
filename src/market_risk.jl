# Market risk: bond losses and the yield movements that drive them.

# ---------------------------------------------------------------------------
# Market risk: bonds and the reserves' response to yields (docs/capital-models.md section 6.5)
# ---------------------------------------------------------------------------

# The generator for one (seed, simulated year) of the yield's own movement.
yield_rng(seed, year) =
  keyed_rng("CapitalModel.yield_moves seed=$(seed) year=$(year)")

"""
    yield_changes(a, f; years, seed, ntasks = Threads.nthreads()) -> Vector{Float64}

One change in the yield per simulated year, in points (2.0 is two points):
`market.yield_per_inflation` points per 1% of inflation surprise (`f[i] - 1`,
where `f` is `inflation_factors`, or no surprise if `f` is `nothing`), plus an
unrelated normal movement with standard deviation `market.yield_sd` points.
Each (seed, simulated year) has its own generator, so the result does not
depend on `ntasks` or on the number of threads.
"""
function yield_changes(a::Assumptions, f; years::Integer, seed::Integer,
                       ntasks::Integer = Threads.nthreads())::Vector{Float64}
  years >= 0 || throw(ArgumentError("years must be at least 0, got $years"))
  ntasks >= 1 || throw(ArgumentError("ntasks must be at least 1, got $ntasks"))
  f === nothing || length(f) == years ||
    throw(ArgumentError("need one inflation factor per year ($years), got $(length(f))"))
  k = num(a, "market.yield_per_inflation")
  sd = num(a, "market.yield_sd")
  dy = Vector{Float64}(undef, years)
  function fill_rows!(rows)
    for i in rows
      s = f === nothing ? 0.0 : f[i] - 1
      dy[i] = k * 100 * s + sd * randn(yield_rng(seed, i))
    end
  end
  in_tasks(fill_rows!, years, ntasks)
  dy
end

"""
    bond_loss(a, dy) -> Float64

The loss on the bonds when the yield rises by `dy` points: `market.assets`
times `market.duration` per cent per point. A rise is a loss (positive).
"""
bond_loss(a::Assumptions, dy::Real) = num(a, "market.assets") * num(a, "market.duration") / 100 * dy
