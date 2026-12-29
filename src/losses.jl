# Gross losses by class: simulating each class's attritional, large and
# catastrophe losses.

# ---------------------------------------------------------------------------
# Gross losses by class (docs/capital-models.md sections 6.1, 6.2 and 9.7)
# ---------------------------------------------------------------------------

"""
    Losses

Simulated gross losses. Rows are simulated years and columns are `classes`
(property, then liability). `attritional`, `large` and `catastrophe` are the
three kinds of loss; liability has no catastrophe loss, so its column is zero.
"""
struct Losses
  classes::Vector{String}
  attritional::Matrix{Float64}
  large::Matrix{Float64}
  catastrophe::Matrix{Float64}
end

# A lognormal with the given mean and coefficient of variation.
function lognormal(mean::Float64, cv::Float64)
  s2 = log(1 + cv^2)
  LogNormal(log(mean) - s2 / 2, sqrt(s2))
end

# A Poisson count of claims with sizes drawn from `severity`, summed.
function compound(rng, frequency::Poisson, severity::LogNormal)
  k = rand(rng, frequency)
  s = 0.0
  for _ in 1:k
    s += rand(rng, severity)
  end
  s
end

# The generator for one (seed, class, component, simulated year).
loss_rng(seed, class, component, year) =
  keyed_rng("CapitalModel.simulate_losses seed=$(seed) class=$(class) component=$(component) year=$(year)")

"""
    simulate_losses(a; years, seed, ntasks = Threads.nthreads()) -> Losses

Simulate `years` years of gross loss for property and liability. Attritional
loss is lognormal, set by its mean and cv. Large and catastrophe losses are a
Poisson count of lognormal sizes, summed. Liability has no catastrophe loss.

Each (seed, class, component, simulated year) has its own generator, built
from the SHA-256 of a text key, so the result does not depend on `ntasks` or
on the number of threads, and the first `n` years of a longer run equal an
`n`-year run. The work is split into `ntasks` tasks of consecutive years.
"""
function simulate_losses(a::Assumptions; years::Integer, seed::Integer,
                         ntasks::Integer = Threads.nthreads())::Losses
  years >= 0 || throw(ArgumentError("years must be at least 0, got $years"))
  ntasks >= 1 || throw(ArgumentError("ntasks must be at least 1, got $ntasks"))
  pa = lognormal(num(a, "loss.property.attritional.mean"), num(a, "loss.property.attritional.cv"))
  pn = Poisson(num(a, "loss.property.large.frequency"))
  ps = lognormal(num(a, "loss.property.large.severity_mean"), num(a, "loss.property.large.severity_cv"))
  cn = Poisson(num(a, "loss.property.catastrophe.frequency"))
  cs = lognormal(num(a, "loss.property.catastrophe.severity_mean"), num(a, "loss.property.catastrophe.severity_cv"))
  la = lognormal(num(a, "loss.liability.attritional.mean"), num(a, "loss.liability.attritional.cv"))
  ln = Poisson(num(a, "loss.liability.large.frequency"))
  ls = lognormal(num(a, "loss.liability.large.severity_mean"), num(a, "loss.liability.large.severity_cv"))
  att = zeros(years, 2)
  lrg = zeros(years, 2)
  cats = zeros(years, 2)           # the liability column stays zero
  function fill_rows!(rows)
    for i in rows
      att[i, 1] = rand(loss_rng(seed, "property", "attritional", i), pa)
      lrg[i, 1] = compound(loss_rng(seed, "property", "large", i), pn, ps)
      cats[i, 1] = compound(loss_rng(seed, "property", "catastrophe", i), cn, cs)
      att[i, 2] = rand(loss_rng(seed, "liability", "attritional", i), la)
      lrg[i, 2] = compound(loss_rng(seed, "liability", "large", i), ln, ls)
    end
  end
  in_tasks(fill_rows!, years, ntasks)
  Losses(["property", "liability"], att, lrg, cats)
end
