module CapitalModel

export Years, read_years, value_at_risk, tail_value_at_risk, allocate_tvar,
  required_capital, allocated_capital,
  Layer, recovery,
  Independent, GaussianLink, TLink, Comonotone, Countermonotone,
  link_scores, link_years

using Random: Xoshiro, randn, rand
using SHA: sha256

"""
    Years

Simulated years of loss. Rows are simulated years and columns are classes.
`gross` holds losses before reinsurance and `net` holds losses after it.
"""
struct Years
  classes::Vector{String}
  gross::Matrix{Float64}
  net::Matrix{Float64}
end

"""
    read_years(path) -> Years

Read a table with the header `year,<class>_gross,<class>_net,...` and one row
per simulated year. Class names may contain underscores. The `year` column is
read past and not stored. Quoted fields are not supported.
"""
function read_years(path::AbstractString)::Years
  lines = filter(!isempty, strip.(collect(eachline(path))))
  isempty(lines) && throw(ArgumentError("$path is empty"))
  header = strip.(split(lines[1], ','))
  nf = length(header)
  (header[1] == "year" && isodd(nf) && nf >= 3) ||
    throw(ArgumentError("$path: header must be year followed by <class>_gross, <class>_net pairs"))
  nc = (nf - 1) ÷ 2
  classes = String[]
  for j in 1:nc
    g, n = header[2j], header[2j + 1]
    (endswith(g, "_gross") && endswith(n, "_net")) ||
      throw(ArgumentError("$path: columns $(2j) and $(2j + 1) must end in _gross and _net"))
    cg, cn = chopsuffix(g, "_gross"), chopsuffix(n, "_net")
    (cg == cn && !isempty(cg)) ||
      throw(ArgumentError("$path: columns $(2j) and $(2j + 1) must name the same class"))
    push!(classes, String(cg))
  end
  nr = length(lines) - 1
  gross = Matrix{Float64}(undef, nr, nc)
  net = Matrix{Float64}(undef, nr, nc)
  for i in 1:nr
    f = strip.(split(lines[i + 1], ','))
    length(f) == nf ||
      throw(ArgumentError("$path: line $(i + 1) has $(length(f)) fields, expected $nf"))
    for j in 1:nc
      gross[i, j] = parse(Float64, f[2j])
      net[i, j] = parse(Float64, f[2j + 1])
    end
  end
  Years(classes, gross, net)
end

const TOL = 1e-9

# Number of years in the tail, n(1 - p), snapped to a whole number when
# floating-point error has moved it just off one (20 * (1 - 0.9) is 1.9999999999999996).
function tail_count(n::Integer, p::Real)
  0 < p < 1 || throw(ArgumentError("p must lie strictly between 0 and 1, got $p"))
  n > 0 || throw(ArgumentError("need at least one value"))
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
`p` must lie strictly between 0 and 1.
"""
function value_at_risk(x::AbstractVector{<:Real}, p::Real)
  0 < p < 1 || throw(ArgumentError("p must lie strictly between 0 and 1, got $p"))
  n = length(x)
  n > 0 || throw(ArgumentError("need at least one value"))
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

# The model's one reinsurance contract covers property only, and applies to the
# year's total catastrophe loss, not to each event. There is no reinstatement
# premium, and the reinsurer is assumed always to pay: there is no reinsurer
# default. The property columns of data/twenty_years.csv already hold the
# result: gross less net is the recovery in years 19 and 20.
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

"""
Abstract type of the links between two classes, used by `link_scores` and
`link_years`.
"""
abstract type Link end

"Independent: the two classes are paired at random (uncorrelated normal scores)."
struct Independent <: Link end

"Comonotone: worst year of one class beside worst year of the other, and so on."
struct Comonotone <: Link end

"Countermonotone: worst year of one class beside best year of the other, and so on."
struct Countermonotone <: Link end

"GaussianLink(rho): Gaussian copula with correlation parameter `rho`."
struct GaussianLink <: Link
  rho::Float64
  function GaussianLink(rho::Real)
    -1 <= rho <= 1 || throw(ArgumentError("rho must lie between -1 and 1, got $rho"))
    new(rho)
  end
end

"TLink(rho, df): t copula with correlation parameter `rho` and `df` degrees of freedom."
struct TLink <: Link
  rho::Float64
  df::Float64
  function TLink(rho::Real, df::Real)
    -1 <= rho <= 1 || throw(ArgumentError("rho must lie between -1 and 1, got $rho"))
    # Inf would never leave the chi-square loop; below 0.1 the draw can
    # underflow to 0 and give infinite scores.
    (isfinite(df) && df >= 0.1) ||
      throw(ArgumentError("df must be finite and at least 0.1, got $df"))
    new(rho, df)
  end
end

# A generator built from the seed alone, so results do not depend on the number
# of threads or on any global state. The four state words of the Xoshiro are
# the SHA-256 of a text key that includes the seed, read as four big-endian
# 64-bit words.
function seeded_rng(seed::Integer)
  h = sha256("CapitalModel.link_scores seed=$(seed)")
  w = ntuple(i -> foldl((a, b) -> (a << 8) | UInt64(b), h[8i-7:8i]; init = UInt64(0)), 4)
  Xoshiro(w...)
end

# Gamma(a, 1) by Marsaglia and Tsang (2000); for a < 1, Gamma(a + 1) * U^(1/a).
function rand_gamma(rng, a::Float64)
  a < 1 && return rand_gamma(rng, a + 1) * rand(rng)^(1 / a)
  d = a - 1 / 3
  c = 1 / sqrt(9d)
  while true
    x = randn(rng)
    v = (1 + c * x)^3
    v <= 0 && continue
    u = rand(rng)
    log(u) < 0.5 * x^2 + d - d * v + d * log(v) && return d * v
  end
end

# Chi-square with df degrees of freedom is Gamma(df / 2) times 2.
rand_chisq(rng, df::Float64) = 2 * rand_gamma(rng, df / 2)

"""
    link_scores(link, n; seed) -> Matrix{Float64}

`n` rows of two scores, one column per class; a higher score means a worse
year. Only the ranks of the scores are used, so no distribution function is
applied.

- `Independent()`: two uncorrelated standard normals.
- `GaussianLink(rho)`: standard normals with correlation `rho`.
- `TLink(rho, df)`: the Gaussian pair, divided by one shared
  `sqrt(chisq(df) / df)` per row.
- `Comonotone()`: the first score repeated.
- `Countermonotone()`: the first score negated.

The numbers come from a generator built from `seed` alone, so the result does
not depend on the number of threads.
"""
function link_scores(link::Link, n::Integer; seed::Integer)::Matrix{Float64}
  n >= 0 || throw(ArgumentError("n must be at least 0, got $n"))
  rng = seeded_rng(seed)
  s = Matrix{Float64}(undef, n, 2)
  for i in 1:n
    z1 = randn(rng)
    z2 = randn(rng)
    if link isa Independent
      s[i, 1] = z1; s[i, 2] = z2
    elseif link isa Comonotone
      s[i, 1] = z1; s[i, 2] = z1
    elseif link isa Countermonotone
      s[i, 1] = z1; s[i, 2] = -z1
    elseif link isa GaussianLink
      r = link.rho
      s[i, 1] = z1; s[i, 2] = r * z1 + sqrt(1 - r^2) * z2
    elseif link isa TLink
      r = link.rho
      w = sqrt(rand_chisq(rng, link.df) / link.df)   # one shared draw per row
      s[i, 1] = z1 / w; s[i, 2] = (r * z1 + sqrt(1 - r^2) * z2) / w
    else
      throw(ArgumentError("unknown link $(typeof(link))"))
    end
  end
  s
end


"""
    link_years(y::Years, link; seed) -> Years

Pair the two classes' simulated years as `link` says, by re-ordering stored
years, not by simulating new ones. The first class is unchanged. The second
class's whole rows (gross and net together) are moved, so that the rank of its
gross loss against the first class's gross loss follows the ranks of the two
columns of `link_scores(link, n; seed)`. Each class keeps exactly its own
values. Years with equal gross loss are taken in row order. Throws an
`ArgumentError` unless `y` has exactly two classes.
"""
function link_years(y::Years, link::Link; seed::Integer)::Years
  (length(y.classes) == 2 && size(y.gross, 2) == 2 && size(y.net, 2) == 2) ||
    throw(ArgumentError("link_years needs exactly two classes, got $(size(y.gross, 2))"))
  size(y.gross) == size(y.net) ||
    throw(ArgumentError("gross and net must have the same size"))
  n = size(y.gross, 1)
  s = link_scores(link, n; seed = seed)
  r1 = invperm(sortperm(s[:, 1]))     # rank of each score row in column 1
  r2 = invperm(sortperm(s[:, 2]))     # and in column 2
  p1 = sortperm(y.gross[:, 1])        # p1[k]: row of the k-th smallest first-class gross
  p2 = sortperm(y.gross[:, 2])        # p2[k]: the same for the second class
  idx = Vector{Int}(undef, n)         # idx[i]: second-class row placed in row i
  for k in 1:n
    idx[p1[r1[k]]] = p2[r2[k]]
  end
  gross = copy(y.gross)
  net = copy(y.net)
  gross[:, 2] = y.gross[idx, 2]
  net[:, 2] = y.net[idx, 2]
  Years(copy(y.classes), gross, net)
end

end
