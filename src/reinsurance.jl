# Reinsurance: the property catastrophe layer and what it recovers.

# The model's one reinsurance contract covers property only, and applies to the
# year's total catastrophe loss, not to each event. There is no reinstatement
# premium. The reinsurer may fail (`default_losses`, the `default` column of
# `run_model`); `recovery` is what it owes either way. The property columns of
# data/twenty_years.csv already hold the result: gross less net is the
# recovery in years 19 and 20.
"""
    Layer(retention, limit)

A catastrophe layer: it pays the part of a loss above `retention`, up to
`limit` (`docs/capital-models.md` sections 4.2 and 6.3). Both must be at least
zero; `limit` may be `Inf` for unlimited cover.
"""
struct Layer
  retention::Float64
  limit::Float64
  function Layer(retention::Real, limit::Real)
    retention >= 0 || throw(ArgumentError("retention must be at least 0, got $retention"))
    limit >= 0 || throw(ArgumentError("limit must be at least 0, got $limit"))
    new(retention, limit)
  end
end

# A layer is a single value under broadcasting, so `recovery.(layer, losses)` works.
Base.broadcastable(l::Layer) = Ref(l)

"""
    recovery(layer, loss)

What `layer` pays on `loss`: `min(max(loss - retention, 0), limit)`.
"""
recovery(l::Layer, loss::Real) = min(max(loss - l.retention, 0.0), l.limit)

# The loss at which `layer` is exhausted: from there on it pays its whole limit.
exhaustion(l::Layer) = l.retention + l.limit

# The property catastrophe cover of the assumptions, the one place it is built:
# for the run's recoveries and for the reinsurer's stressed default probability.
property_layer(a) =
  Layer(num(a, "reinsurance.property.retention"), num(a, "reinsurance.property.limit"))
