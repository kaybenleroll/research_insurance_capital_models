# Links between classes: the link types, their scores and the generator they
# are drawn from, and pairing two classes' years by the scores.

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

# The bounds of the link parameters, the one place each is written: the
# constructors below and the value rules of link.rho, link.reserve_*.rho and
# link.degrees_of_freedom in src/assumptions.jl use them. A df of Inf would never
# leave the chi-square loop; below 0.1 the draw can underflow to 0 and give
# infinite scores.
possible_rho(rho::Real) = -1 <= rho <= 1
possible_df(df::Real) = isfinite(df) && df >= 0.1

"GaussianLink(rho): Gaussian copula with correlation parameter `rho`."
struct GaussianLink <: Link
  rho::Float64
  function GaussianLink(rho::Real)
    possible_rho(rho) || throw(ArgumentError("rho must lie between -1 and 1, got $rho"))
    new(rho)
  end
end

"TLink(rho, df): t copula with correlation parameter `rho` and `df` degrees of freedom."
struct TLink <: Link
  rho::Float64
  df::Float64
  function TLink(rho::Real, df::Real)
    possible_rho(rho) || throw(ArgumentError("rho must lie between -1 and 1, got $rho"))
    possible_df(df) ||
      throw(ArgumentError("df must be finite and at least 0.1, got $df"))
    new(rho, df)
  end
end

# A generator built from the seed alone, so results do not depend on the number
# of threads or on any global state. The four state words of the Xoshiro are
# the SHA-256 of a text key that includes the seed, read as four big-endian
# 64-bit words.
seeded_rng(seed::Integer) = keyed_rng("CapitalModel.link_scores seed=$(seed)")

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
link_scores(link::Link, n::Integer; seed::Integer)::Matrix{Float64} =
  link_scores(link, n, seeded_rng(seed))

# The scores of `link_scores`, drawn from the generator `rng`.
# The links are a small closed set, so they are told apart by an `isa` chain
# rather than one method per link: a new link needs parse_link, link_spec,
# assumed_link, LINK_TYPES and the usage text changed as well, so dispatch would
# not make it a one-place change, and the chain keeps in one loop the draws
# every link shares: z1 and z2 are drawn for every row, before the t link's
# chi-square draw, which the seeded output depends on.
function link_scores(link::Link, n::Integer, rng)::Matrix{Float64}
  n >= 0 || throw(ArgumentError("n must be at least 0, got $n"))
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


# The order that pairs `x2` with `x1` as the two columns of the scores `s`
# say: `idx[i]` is the row of `x2` placed beside row `i` of `x1`, so that the
# rank of `x2[idx]` against `x1` follows the ranks of `s[:, 2]` against
# `s[:, 1]`. Equal values are taken in row order.
function link_order(x1::AbstractVector, x2::AbstractVector, s::AbstractMatrix)::Vector{Int}
  n = length(x1)
  (length(x2) == n && size(s, 1) == n) ||
    throw(ArgumentError("link_order needs equal lengths, got $(length(x1)), $(length(x2)) and $(size(s, 1))"))
  r1 = invperm(sortperm(s[:, 1]))     # rank of each score row in column 1
  r2 = invperm(sortperm(s[:, 2]))     # and in column 2
  p1 = sortperm(x1)                   # p1[k]: row of the k-th smallest of x1
  p2 = sortperm(x2)                   # p2[k]: the same for x2
  idx = Vector{Int}(undef, n)
  for k in 1:n
    idx[p1[r1[k]]] = p2[r2[k]]
  end
  idx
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
  length(y.classes) == 2 ||
    throw(ArgumentError("link_years needs exactly two classes, got $(length(y.classes))"))
  n = size(y.gross, 1)
  idx = link_order(y.gross[:, 1], y.gross[:, 2], link_scores(link, n; seed = seed))
  gross = copy(y.gross)
  net = copy(y.net)
  gross[:, 2] = y.gross[idx, 2]
  net[:, 2] = y.net[idx, 2]
  Years(copy(y.classes), gross, net)
end
