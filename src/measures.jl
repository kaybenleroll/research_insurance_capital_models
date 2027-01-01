# Risk measures and capital: the 99.5% confidence level, VaR and TVaR, required
# capital, and its allocation to classes by co-TVaR and spread VaR.

const TOL = 1e-9

# The confidence level of the model's headline figures, 99.5%. `capital_summary`
# and `simulation_range` use it, and so do the scripts. Their output keys
# (`var995`, `tvar995`, `allocated_tvar995_<column>` and the like) name the
# level, so a change here means renaming them, and the scripts that read them.
# The keys are written by hand, not built from this constant: they are the
# names of the output (the printed summary, the scripts' CSV, README.md), and a
# key built from the value would rename the output silently when it changed.
const CONFIDENCE = 0.995

# The checks that the measures share, in this order: the level `p` strictly
# between 0 and 1, then at least one value among the `n`.
function check_level_and_count(p::Real, n::Integer)
  0 < p < 1 || throw(ArgumentError("p must lie strictly between 0 and 1, got $p"))
  n > 0 || throw(ArgumentError("need at least one value"))
  nothing
end

# Number of years in the tail, n(1 - p), snapped to a whole number when
# floating-point error has moved it just off one (20 * (1 - 0.9) is 1.9999999999999996).
function tail_count(n::Integer, p::Real)
  check_level_and_count(p, n)
  m = n * (1 - p)
  r = round(m)
  m = abs(m - r) < TOL ? r : m
  # A p so close to 1 that no year is left in the tail would divide by zero.
  m > 0 || throw(ArgumentError("p = $p leaves no year in the tail of $n"))
  m
end

"""
    value_at_risk(x, p)

The `ceil(n*p)`-th smallest of the `n` values in `x`, with no interpolation.
`p` must be above 0 and below 1.
"""
function value_at_risk(x::AbstractVector{<:Real}, p::Real)
  n = length(x)
  check_level_and_count(p, n)
  k = clamp(ceil(Int, n * p - TOL), 1, n)
  partialsort(x, k)
end

"""
    tail_value_at_risk(x, p)

The average of the largest `n*(1-p)` values of `x`. If `n*(1-p)` is not whole,
the next value takes the fractional weight. This is not the average of losses
at or above the VaR.
"""
function tail_value_at_risk(x::AbstractVector{<:Real}, p::Real)
  m = tail_count(length(x), p)
  s = sort(x; rev = true)
  k = floor(Int, m)
  f = m - k
  (sum(s[1:k]; init = 0.0) + (f > 0 ? f * s[k + 1] : 0.0)) / m
end

"""
    allocate_tvar(losses, p) -> Vector{Float64}

Co-TVaR: each class's average loss over the years in the tail of the total.
Rows are simulated years and columns are classes. Years tied at the tail
boundary share the remaining weight equally, so the parts add to the total TVaR.
"""
function allocate_tvar(losses::AbstractMatrix{<:Real}, p::Real)::Vector{Float64}
  t = vec(sum(losses; dims = 2))
  m = tail_count(length(t), p)
  b = sort(t; rev = true)[ceil(Int, m)]
  above = t .> b
  tied = t .== b
  w = zeros(length(t))
  w[above] .= 1.0
  w[tied] .= (m - count(above)) / count(tied)
  vec(w' * losses) ./ m
end

"""
    required_capital(total_loss, premium, p; measure = :tvar)

The TVaR (`:tvar`) or VaR (`:var`) of the total net loss at level `p`, less the
total net premium.
"""
function required_capital(total_loss, premium, p; measure::Symbol = :tvar)
  if measure == :tvar
    tail_value_at_risk(total_loss, p) - premium
  elseif measure == :var
    value_at_risk(total_loss, p) - premium
  else
    throw(ArgumentError("measure must be :tvar or :var, got :$measure"))
  end
end

"""
    allocated_capital(losses, premiums, p) -> Vector{Float64}

Each class's co-TVaR at level `p` less its premium. Rows of `losses` are
simulated years and columns are classes.
"""
function allocated_capital(losses::AbstractMatrix{<:Real},
                           premiums::AbstractVector{<:Real}, p::Real)::Vector{Float64}
  length(premiums) == size(losses, 2) ||
    throw(ArgumentError("need one premium per class"))
  allocate_tvar(losses, p) .- premiums
end

"""
    var_band(n, p) -> UnitRange{Int}

The band of ranks (rank 1 is the smallest) that spread VaR averages over:
from `ceil(n p - h)` to `ceil(n p + h)`, with `h = 1.96 sqrt(n p (1 - p))`,
kept within 1 to `n` (`docs/capital-models.md` section 8.4). For 100,000
values at 0.995 it is `99457:99544`.
"""
function var_band(n::Integer, p::Real)
  check_level_and_count(p, n)
  h = 1.96 * sqrt(n * p * (1 - p))
  lo = clamp(ceil(Int, n * p - h - TOL), 1, n)
  hi = clamp(ceil(Int, n * p + h - TOL), 1, n)
  lo:hi
end

"""
    allocate_var(losses, p; ranks = var_band(size(losses, 1), p)) -> Vector{Float64}

Spread VaR (`docs/capital-models.md` sections 7.4 and 8.4). Rows of `losses`
are simulated years and columns are classes. Each class's loss is averaged over
the years whose total has a rank in `ranks` (rank 1 is the smallest total),
then the averages are scaled to add up to `value_at_risk` of the total. Years
with the same total are averaged, so row order makes no difference.
"""
function allocate_var(losses::AbstractMatrix{<:Real}, p::Real;
                      ranks::AbstractUnitRange{<:Integer} = var_band(size(losses, 1), p))::Vector{Float64}
  n = size(losses, 1)
  t = vec(sum(losses; dims = 2))
  v = value_at_risk(t, p)
  (!isempty(ranks) && first(ranks) >= 1 && last(ranks) <= n) ||
    throw(ArgumentError("ranks must be a non-empty range within 1:$n, got $ranks"))
  o = sortperm(t)
  s = t[o]
  m = zeros(size(losses, 2))
  for k in ranks
    g = o[searchsortedfirst(s, s[k]):searchsortedlast(s, s[k])]   # rows tied at rank k
    m .+= vec(sum(losses[g, :]; dims = 1)) ./ length(g)
  end
  m ./= length(ranks)
  b = sum(m)
  b != 0 || throw(ArgumentError("the band's average total is zero, so it cannot be scaled to the VaR"))
  m .* (v / b)
end

"""
    allocated_var_capital(losses, premiums, p) -> Vector{Float64}

Each class's spread VaR at level `p` (see `allocate_var`) less its premium. The
parts add up to `required_capital(total, sum(premiums), p; measure = :var)`.
"""
function allocated_var_capital(losses::AbstractMatrix{<:Real},
                               premiums::AbstractVector{<:Real}, p::Real)::Vector{Float64}
  length(premiums) == size(losses, 2) ||
    throw(ArgumentError("need one premium per class"))
  allocate_var(losses, p) .- premiums
end
