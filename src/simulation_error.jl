# Simulation error: the range of the 99.5% VaR and TVaR over seeds.

# ---------------------------------------------------------------------------
# Simulation error of the 99.5% VaR and TVaR (docs/capital-models.md section 8.4)
# ---------------------------------------------------------------------------

"""
    seed_range(centre, values; level = 0.95) -> (low, high)

`centre` less and plus the half-width `t * s`, where `s` is the sample
standard deviation of `values` (divided by `n - 1`) and `t` is the two-sided
`level` quantile of the t distribution with `n - 1` degrees of freedom, `n`
being the number of values. The half-width is not divided by `sqrt(n)`: it is
the spread of one run's figure, not of the average of the runs. Throws an
`ArgumentError` for fewer than two values or a `level` outside (0, 1).
"""
function seed_range(centre::Real, values::AbstractVector{<:Real}; level::Real = 0.95)
  n = length(values)
  n >= 2 || throw(ArgumentError("need at least two values, got $n"))
  0 < level < 1 || throw(ArgumentError("level must lie strictly between 0 and 1, got $level"))
  m = sum(values) / n
  s = sqrt(sum(v -> (v - m)^2, values) / (n - 1))
  h = quantile(TDist(n - 1), (1 + level) / 2) * s
  (Float64(centre - h), Float64(centre + h))
end

"""
    simulation_range(a; years, seed, link = assumed_link(a), cover = true, batches = 10,
                     without = String[], reserves = load_reserves(a))
      -> (var995 = (low, high), tvar995 = (low, high))

A 95% range for the 99.5% VaR and TVaR of the total net loss, from
simulation error alone. Runs `run_model` `batches` times, at seeds `seed` to
`seed + batches - 1`, each with the same `years`, `link`, `cover`,
`without` and `reserves` (read once; the default `load_reserves(a)` reads the
triangles from the repository's data directory, `DATA_DIR`, not from beside
the file that `a` was loaded from), and
gives `seed_range` of each figure, centred on the run at `seed`. Like
`run_model`, the result does not depend on the number of threads. It says
nothing about parameter or model uncertainty.
"""
function simulation_range(a::Assumptions; years::Integer, seed::Integer,
                          link::Link = assumed_link(a), cover::Bool = true,
                          batches::Integer = 10, without::AbstractVector = String[],
                          reserves = load_reserves(a))
  batches >= 2 || throw(ArgumentError("batches must be at least 2, got $batches"))
  check_without(without)
  p = CONFIDENCE
  vs = Float64[]
  ts = Float64[]
  for s in seed:(seed + batches - 1)
    y = run_model(a; years = years, seed = s, link = link, cover = cover,
                  without = without, reserves = reserves)
    total = vec(sum(y.net; dims = 2))
    push!(vs, value_at_risk(total, p))
    push!(ts, tail_value_at_risk(total, p))
  end
  (var995 = seed_range(vs[1], vs), tvar995 = seed_range(ts[1], ts))
end
