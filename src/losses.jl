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

# The distributions of each class's losses, the one place they are written: for
# the draws of `simulate_losses` and the means of `expected_gross_losses`. An
# attritional loss has one distribution; a large or catastrophe loss has two,
# of the count and of the size of a claim. A component added here is in the
# expected losses at once, but needs its own draw in `simulate_losses`.
function loss_distributions(a::Assumptions)
  total(id) = lognormal(num(a, "$id.mean"), num(a, "$id.cv"))
  claims(id) = (Poisson(num(a, "$id.frequency")),
                lognormal(num(a, "$id.severity_mean"), num(a, "$id.severity_cv")))
  (property = (attritional = total("loss.property.attritional"),
               large = claims("loss.property.large"),
               catastrophe = claims("loss.property.catastrophe")),
   liability = (attritional = total("loss.liability.attritional"),
                large = claims("loss.liability.large")))
end

# The expected loss of one component of `loss_distributions`.
expected_loss(d::LogNormal) = mean(d)
expected_loss((frequency, severity)::Tuple{Poisson, LogNormal}) = mean(frequency) * mean(severity)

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
  (; property, liability) = loss_distributions(a)
  att = zeros(years, 2)
  lrg = zeros(years, 2)
  cats = zeros(years, 2)           # the liability column stays zero
  function fill_rows!(rows)
    for i in rows
      att[i, 1] = rand(loss_rng(seed, "property", "attritional", i), property.attritional)
      lrg[i, 1] = compound(loss_rng(seed, "property", "large", i), property.large...)
      cats[i, 1] = compound(loss_rng(seed, "property", "catastrophe", i), property.catastrophe...)
      att[i, 2] = rand(loss_rng(seed, "liability", "attritional", i), liability.attritional)
      lrg[i, 2] = compound(loss_rng(seed, "liability", "large", i), liability.large...)
    end
  end
  in_tasks(fill_rows!, years, ntasks)
  Losses(["property", "liability"], att, lrg, cats)
end
