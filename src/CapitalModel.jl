module CapitalModel

export Years, read_years, value_at_risk, tail_value_at_risk, allocate_tvar,
  required_capital, allocated_capital, var_band, allocate_var, allocated_var_capital,
  Layer, recovery,
  Independent, GaussianLink, TLink, Comonotone, Countermonotone,
  link_scores, link_years,
  Assumptions, load_assumptions, loss_ratios, Losses, simulate_losses,
  run_model, write_years, inflation_factors, value_payments,
  seed_range, simulation_range,
  Triangle, read_triangle, chain_ladder, mack_errors, merz_wuthrich_errors,
  one_year_result, load_reserves, simulate_reserve, simulate_ultimate

using Random: Xoshiro, randn, rand
using SHA: sha256
using TOML
using Distributions: LogNormal, Normal, Poisson, TDist, quantile

"""
    Years(classes, gross, net)

Simulated years of loss. Rows are simulated years and columns are classes.
`gross` holds losses before reinsurance and `net` holds losses after it.
The arguments are converted to `Vector{String}` and `Matrix{Float64}`.
Throws an `ArgumentError` if `gross` and `net` differ in size, or if the
number of class names differs from the number of columns, so a `Years` value
is consistent when it is built. The fields are not copied, so do not resize
them in place afterwards.
"""
struct Years
  classes::Vector{String}
  gross::Matrix{Float64}
  net::Matrix{Float64}
  function Years(classes::AbstractVector, gross::AbstractMatrix, net::AbstractMatrix)
    size(gross) == size(net) ||
      throw(ArgumentError("gross is $(size(gross)) but net is $(size(net))"))
    length(classes) == size(gross, 2) ||
      throw(ArgumentError("$(length(classes)) class names for $(size(gross, 2)) columns"))
    new(classes, gross, net)
  end
end

# The lines of the file at `path` that hold data, each with its line number in
# the file (counting from 1, blank and comment lines included) and stripped of
# surrounding space. Empty lines are dropped, and with `comments`, lines
# starting with `#` too.
function data_lines(path::AbstractString; comments::Bool = false)
  out = Tuple{Int, String}[]
  for (n, l) in enumerate(eachline(path))
    s = strip(l)
    (isempty(s) || (comments && startswith(s, "#"))) || push!(out, (n, String(s)))
  end
  out
end

# The number in one field of a data file. Throws an `ArgumentError` naming the
# file, its line, the column (counted from 1) with its header name, and the text.
function parse_cell(::Type{T}, path::AbstractString, line::Integer, column::Integer,
                    name::AbstractString, text::AbstractString) where {T <: Real}
  v = tryparse(T, text)
  v === nothing || return v
  what = T <: Integer ? "a whole number" : "a number"
  throw(ArgumentError("$path: line $line, column $column ($name): \"$text\" is not $what"))
end

"""
    read_years(path) -> Years

Read a table with the header `year,<class>_gross,<class>_net,...` and one row
per simulated year. Class names may contain underscores. The `year` column is
read past and not stored. Quoted fields are not supported.
"""
function read_years(path::AbstractString)::Years
  lines = data_lines(path)
  isempty(lines) && throw(ArgumentError("$path is empty"))
  header = strip.(split(lines[1][2], ','))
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
    ln, l = lines[i + 1]
    f = strip.(split(l, ','))
    length(f) == nf ||
      throw(ArgumentError("$path: line $ln has $(length(f)) fields, expected $nf"))
    for j in 1:nc
      gross[i, j] = parse_cell(Float64, path, ln, 2j, header[2j], f[2j])
      net[i, j] = parse_cell(Float64, path, ln, 2j + 1, header[2j + 1], f[2j + 1])
    end
  end
  Years(classes, gross, net)
end

const TOL = 1e-9

# The confidence level of the model's headline figures, 99.5%. `capital_summary`
# and `simulation_range` use it, and so do the scripts. Their output keys
# (`var995`, `tvar995`, `allocated_tvar995_<column>` and the like) name the
# level, so a change here means renaming them, and the scripts that read them.
const CONFIDENCE = 0.995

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

"""
    var_band(n, p) -> UnitRange{Int}

The band of ranks (rank 1 is the smallest) that spread VaR averages over:
from `ceil(n p - h)` to `ceil(n p + h)`, with `h = 1.96 sqrt(n p (1 - p))`,
kept within 1 to `n` (`docs/capital-models.md` section 8.4). For 100,000
values at 0.995 it is `99457:99544`.
"""
function var_band(n::Integer, p::Real)
  0 < p < 1 || throw(ArgumentError("p must lie strictly between 0 and 1, got $p"))
  n > 0 || throw(ArgumentError("need at least one value"))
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
seeded_rng(seed::Integer) = keyed_rng("CapitalModel.link_scores seed=$(seed)")

# A generator whose four state words are the SHA-256 of `key`, read as four
# big-endian 64-bit words.
function keyed_rng(key::AbstractString)
  h = sha256(key)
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
link_scores(link::Link, n::Integer; seed::Integer)::Matrix{Float64} =
  link_scores(link, n, seeded_rng(seed))

# The scores of `link_scores`, drawn from the generator `rng`.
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


# ---------------------------------------------------------------------------
# Assumptions held as data (docs/capital-models.md sections 8.2 and 11.3)
# ---------------------------------------------------------------------------

# The fields every entry must have.
const ASSUMPTION_FIELDS = ["id", "value", "unit", "owner", "reason",
                           "alternatives", "disproof", "invented"]

const LINK_TYPES = ["independent", "gaussian", "t", "comonotone", "countermonotone"]

# Whether `v` is a real number, not a Bool, from `lo` to `hi` (both allowed),
# and with `finite`, not infinite or NaN.
function real_within(v, lo::Real, hi::Real; finite::Bool = false)::Bool
  v isa Real && !(v isa Bool) && (!finite || isfinite(v)) && lo <= v <= hi
end

# The rule for one assumption's value: `accepts(v)` says whether `v` is allowed,
# and `problem` is what the error says after the id, as in
# "<path>: <id><problem>, got <v>".
struct ValueRule
  accepts::Function
  problem::String
end

const AT_LEAST_0 = ValueRule(v -> real_within(v, 0, Inf; finite = true), ": value must be a number of at least 0")
const MINUS_1_TO_1 = ValueRule(v -> real_within(v, -1, 1), " must be a number between -1 and 1")
const ZERO_TO_1 = ValueRule(v -> real_within(v, 0, 1), " must be a number between 0 and 1")
const AT_LEAST_1 = ValueRule(v -> real_within(v, 1, Inf; finite = true), " must be a finite number of at least 1")
const AT_LEAST_0_1 = ValueRule(v -> real_within(v, 0.1, Inf; finite = true), " must be a finite number of at least 0.1")
const ONE_OF_LINK_TYPES = ValueRule(v -> v in LINK_TYPES, " must be one of $(join(LINK_TYPES, ", "))")

# Every id that data/assumptions.toml must hold, once each, and no other, with
# the rule for its value. The order is that of ASSUMPTION_IDS, which decides
# which missing id is reported first.
const ASSUMPTION_RULES = [
  "own_funds" => AT_LEAST_0,
  "premium.property.gross" => AT_LEAST_0, "premium.liability.gross" => AT_LEAST_0,
  "reinsurance.property.retention" => AT_LEAST_0, "reinsurance.property.limit" => AT_LEAST_0,
  "reinsurance.property.premium" => AT_LEAST_0,
  "loss.property.attritional.mean" => AT_LEAST_0, "loss.property.attritional.cv" => AT_LEAST_0,
  "loss.property.large.frequency" => AT_LEAST_0, "loss.property.large.severity_mean" => AT_LEAST_0,
  "loss.property.large.severity_cv" => AT_LEAST_0,
  "loss.property.catastrophe.frequency" => AT_LEAST_0, "loss.property.catastrophe.severity_mean" => AT_LEAST_0,
  "loss.property.catastrophe.severity_cv" => AT_LEAST_0,
  "loss.liability.attritional.mean" => AT_LEAST_0, "loss.liability.attritional.cv" => AT_LEAST_0,
  "loss.liability.large.frequency" => AT_LEAST_0, "loss.liability.large.severity_mean" => AT_LEAST_0,
  "loss.liability.large.severity_cv" => AT_LEAST_0,
  "link.type" => ONE_OF_LINK_TYPES, "link.rho" => MINUS_1_TO_1, "link.degrees_of_freedom" => AT_LEAST_0_1,
  "economy.inflation.cv" => AT_LEAST_0,
  "reserve.liability.tail_factor" => AT_LEAST_1,
  "link.reserve_property.rho" => MINUS_1_TO_1, "link.reserve_liability.rho" => MINUS_1_TO_1,
  "economy.expected_inflation" => AT_LEAST_0, "economy.yield" => AT_LEAST_0,
  "economy.inflation.carry_over" => ZERO_TO_1,
  "market.assets" => AT_LEAST_0, "market.duration" => AT_LEAST_0,
  "market.yield_per_inflation" => AT_LEAST_0, "market.yield_sd" => AT_LEAST_0,
  "credit.default_probability" => ZERO_TO_1, "credit.default_probability_stressed" => ZERO_TO_1,
  "credit.loss_given_default" => ZERO_TO_1,
  "operational.frequency" => AT_LEAST_0, "operational.typical_cost" => AT_LEAST_0,
  "operational.severe_cost" => AT_LEAST_0, "operational.catastrophe_multiplier" => AT_LEAST_0,
  "plan.property.loss_ratio" => AT_LEAST_0, "plan.liability.loss_ratio" => AT_LEAST_0,
]

# The ids, in the order above.
const ASSUMPTION_IDS = first.(ASSUMPTION_RULES)

# Each id's rule, looked up by id.
const RULE_OF_ID = Dict(ASSUMPTION_RULES)

"""
    Assumptions

The insurer's assumptions as read by `load_assumptions`: one entry (a `Dict`
of its fields) per id. `a[id]` is the entry's `value`.
"""
struct Assumptions
  entries::Dict{String, Dict{String, Any}}
end

Base.getindex(a::Assumptions, id::AbstractString) = a.entries[id]["value"]

# A numeric assumption as Float64.
num(a::Assumptions, id::AbstractString) = Float64(a[id])

# The list of entries in `t`, a parsed TOML file; `path` names it in the error.
function assumption_list(t::AbstractDict, path::AbstractString)::AbstractVector
  list = get(t, "assumption", nothing)
  list isa AbstractVector ||
    throw(ArgumentError("$path: no [[assumption]] tables"))
  list
end

# Check the fields of `e`, entry `i` of the file `path`, but not its value, and
# return its id. `taken` holds the ids of the entries before it.
function check_entry(e, i::Integer, taken, path::AbstractString)::String
  e isa AbstractDict || throw(ArgumentError("$path: assumption $i is not a table"))
  for f in ASSUMPTION_FIELDS
    haskey(e, f) || throw(ArgumentError("$path: assumption $i lacks the field $f"))
  end
  id = e["id"]
  id isa String || throw(ArgumentError("$path: assumption $i has an id that is not text"))
  id in taken && throw(ArgumentError("$path: id $id is repeated"))
  id in ASSUMPTION_IDS || throw(ArgumentError("$path: unknown id $id"))
  for f in ("unit", "owner", "reason", "disproof")
    e[f] isa String || throw(ArgumentError("$path: $id: $f must be text"))
  end
  e["alternatives"] isa AbstractVector ||
    throw(ArgumentError("$path: $id: alternatives must be an array"))
  e["invented"] isa Bool || throw(ArgumentError("$path: $id: invented must be true or false"))
  if startswith(id, "plan.")
    get(e, "gap_reason", nothing) isa String ||
      throw(ArgumentError("$path: $id: a plan loss ratio needs a gap_reason"))
  end
  id
end

# Throw an ArgumentError unless `v` is allowed as the value of the known id `id`.
function check_value(id::AbstractString, v, path::AbstractString)
  r = RULE_OF_ID[id]
  r.accepts(v) || throw(ArgumentError("$path: $id$(r.problem), got $v"))
  nothing
end

# Throw an ArgumentError naming the first id of ASSUMPTION_IDS not in `found`.
function check_complete(found, path::AbstractString)
  for id in ASSUMPTION_IDS
    id in found || throw(ArgumentError("$path: id $id is missing"))
  end
  nothing
end

"""
    load_assumptions(path) -> Assumptions

Read a TOML file of `[[assumption]]` tables, each with `id`, `value`, `unit`,
`owner`, `reason`, `alternatives` (an array), `disproof` and `invented` (a
boolean). Plan loss ratios must also have `gap_reason`. Throws an
`ArgumentError` if an entry lacks a field, if an id is repeated, missing or
unknown, or if a value has the wrong type or is out of range.
"""
function load_assumptions(path::AbstractString)::Assumptions
  list = assumption_list(TOML.parsefile(path), path)
  entries = Dict{String, Dict{String, Any}}()
  for (i, e) in enumerate(list)
    id = check_entry(e, i, keys(entries), path)
    check_value(id, e["value"], path)
    entries[id] = Dict{String, Any}(e)
  end
  check_complete(keys(entries), path)
  a = Assumptions(entries)
  check_operational(a; source = path)
  a
end

# Expected loss of a Poisson count of claims of mean size `severity_mean`.
compound_mean(frequency, severity_mean) = frequency * severity_mean

# Expected gross loss of each class, from the loss parameters alone.
function expected_gross_losses(a::Assumptions)::Vector{Float64}
  p = num(a, "loss.property.attritional.mean") +
      compound_mean(num(a, "loss.property.large.frequency"), num(a, "loss.property.large.severity_mean")) +
      compound_mean(num(a, "loss.property.catastrophe.frequency"), num(a, "loss.property.catastrophe.severity_mean"))
  l = num(a, "loss.liability.attritional.mean") +
      compound_mean(num(a, "loss.liability.large.frequency"), num(a, "loss.liability.large.severity_mean"))
  [p, l]
end

"""
    loss_ratios(a) -> (plan = [property, liability], model = [property, liability])

The plan's loss ratios as given, beside the model's: expected gross loss,
computed from the loss parameters, over gross premium. The simulation never
reads a plan value (`docs/capital-models.md` section 10.1).
"""
function loss_ratios(a::Assumptions)
  premium = [num(a, "premium.property.gross"), num(a, "premium.liability.gross")]
  (plan = [num(a, "plan.property.loss_ratio"), num(a, "plan.liability.loss_ratio")],
   model = expected_gross_losses(a) ./ premium)
end

# ---------------------------------------------------------------------------
# Splitting a run over tasks
# ---------------------------------------------------------------------------

# Run `fill!(rows)` over 1:n in `ntasks` tasks of consecutive rows, and wait
# for them all: task k takes rows div(n (k - 1), ntasks) + 1 to div(n k, ntasks),
# so every row goes to exactly one task, and a task may get none. The one
# place that spawns tasks.
function in_tasks(fill!::Function, n::Integer, ntasks::Integer)
  ntasks >= 1 || throw(ArgumentError("ntasks must be at least 1, got $ntasks"))
  bounds = [div(n * k, ntasks) for k in 0:ntasks]
  tasks = [Threads.@spawn fill!((bounds[k] + 1):bounds[k + 1]) for k in 1:ntasks]
  foreach(wait, tasks)
  nothing
end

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

include("Reserving.jl")

# The risks that `without` can switch off.
const RISKS = ["inflation", "reserve", "market", "default", "operational"]

# Throw an ArgumentError unless every name in `without` is one of RISKS.
function check_without(without)
  for w in without
    (w isa AbstractString && w in RISKS) ||
      throw(ArgumentError("unknown risk $(repr(w)) in without: use $(join(RISKS, ", "))"))
  end
  nothing
end

# ---------------------------------------------------------------------------
# Reserves in the model: link, inflate, value (docs/capital-models.md section 6.4)
# ---------------------------------------------------------------------------

# The running inflation factor of payment year `t`, from `m`, year t - 1's
# (1 for t = 1): m (1 + s c^(t - 1)), with the year's surprise `s` and the
# carry-over `c`. Year t's factor is so (1 + s)(1 + s c)...(1 + s c^(t - 1)),
# for old claims (`discounted_value`) and new business (`new_business_excess`) alike.
carried(m::Float64, s::Float64, c::Float64, t::Integer) = m * (1 + s * c^(t - 1))

# The yearly multiplier of a payment's value: (1 + expected inflation) /
# (1 + `yield`), by default the assumed `economy.yield`.
discount_multiplier(a::Assumptions, yield::Real = num(a, "economy.yield")) =
  (1 + num(a, "economy.expected_inflation")) / (1 + yield)

# The value of `payments` (year t's falling mid-year t) with yearly multiplier
# `g` = (1 + expected inflation) / (1 + yield), a surprise `s` and a carry-over
# `c`: year t's payment is multiplied by (1 + s)(1 + s c)...(1 + s c^(t - 1)).
function discounted_value(payments::AbstractVector{<:Real}, s::Float64, g::Float64, c::Float64)
  m = 1.0
  v = 0.0
  for (t, x) in enumerate(payments)
    m = carried(m, s, c, t)
    v += x * m * g^(t - 0.5)
  end
  v
end

# As above, but with the yield moved from the end of the coming year: `h` =
# (1 + expected inflation) / (1 + new yield). Year 1's payment is discounted
# at the old yield for half a year, as before; year t's (t >= 2) at the old
# yield for the first year and at the new one for t - 1.5 years.
function discounted_value(payments::AbstractVector{<:Real}, s::Float64, g::Float64, c::Float64,
                          h::Float64)
  m = 1.0
  v = 0.0
  for (t, x) in enumerate(payments)
    m = carried(m, s, c, t)
    v += x * m * (t == 1 ? g^0.5 : g * h^(t - 1.5))
  end
  v
end

# The yearly multiplier after the yield has moved by `dy` points (2.0 is two
# points): (1 + expected inflation) / (1 + yield + dy / 100).
function moved_multiplier(a::Assumptions, dy::Real)
  y = num(a, "economy.yield") + dy / 100
  y > -1 || throw(ArgumentError("the yield after a change of $dy points must be above -100%, got $(100y)%"))
  discount_multiplier(a, y)
end

"""
    value_payments(a, payments; surprise = 0.0, yield_change = 0.0) -> Float64

The start-of-year value of `payments`, a list of payments at today's prices,
one per future year, the first falling in the coming year. Each payment falls
mid-year: year t's grows with `economy.expected_inflation` for t - 0.5 years
and is discounted at `economy.yield` for as long, so with the yield equal to
expected inflation the value is the sum of the payments. `surprise` is the
year's inflation surprise, a fraction (0.04 is 4%): it multiplies every
payment by 1 + surprise, and carries on into each later year at
`economy.inflation.carry_over` times the year before, so year t's payment is
multiplied by (1 + s)(1 + s c)...(1 + s c^(t - 1)).

`yield_change` is a move in the yield, in points (2.0 is two points), that
applies from the end of the coming year: year 1's payment is unaffected, and
year t's is discounted at the old yield for one year and at the new yield for
t - 1.5 years. With `yield_change` 0 the value is exactly as without it.
Throws an `ArgumentError` for a surprise of -1 or less, or a new yield of
-100% or less.
"""
function value_payments(a::Assumptions, payments::AbstractVector{<:Real}; surprise::Real = 0.0,
                        yield_change::Real = 0.0)
  surprise > -1 || throw(ArgumentError("surprise must be above -1, got $surprise"))
  g = discount_multiplier(a)
  c = num(a, "economy.inflation.carry_over")
  yield_change == 0 && return discounted_value(payments, Float64(surprise), g, c)
  discounted_value(payments, Float64(surprise), g, c, moved_multiplier(a, yield_change))
end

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

# ---------------------------------------------------------------------------
# Operational risk (docs/capital-models.md section 6.7)
# ---------------------------------------------------------------------------

# Throw an ArgumentError unless the operational costs can set a lognormal:
# a typical cost above 0 and a severe cost above it.
function check_operational(a::Assumptions; source = "assumptions")
  t = num(a, "operational.typical_cost")
  v = num(a, "operational.severe_cost")
  t > 0 || throw(ArgumentError("$source: operational.typical_cost must be above 0, got $t"))
  v > t || throw(ArgumentError("$source: operational.severe_cost ($v) must be above operational.typical_cost ($t)"))
  nothing
end

"""
    operational_cost(a) -> LogNormal

The cost of one operational failure: lognormal, with half of the costs below
`operational.typical_cost` (its median) and one in twenty above
`operational.severe_cost` (its 95th percentile).
"""
function operational_cost(a::Assumptions)
  check_operational(a)
  t = num(a, "operational.typical_cost")
  v = num(a, "operational.severe_cost")
  LogNormal(log(t), (log(v) - log(t)) / quantile(Normal(), 0.95))
end

# The generator for one (seed, simulated year) of operational failures.
operational_rng(seed, year) =
  keyed_rng("CapitalModel.operational seed=$(seed) year=$(year)")

"""
    operational_losses(a, catastrophe; seed, ntasks = Threads.nthreads()) -> Vector{Float64}

Each year's operational loss: a Poisson number of failures with mean
`operational.frequency`, times `operational.catastrophe_multiplier` in a year
whose catastrophe loss `catastrophe[i]` is above 0, each with a cost drawn from
`operational_cost`. Each (seed, simulated year) has its own generator, so the
result does not depend on the link, on inflation or on `ntasks`.
"""
function operational_losses(a::Assumptions, catastrophe::AbstractVector{<:Real}; seed::Integer,
                            ntasks::Integer = Threads.nthreads())::Vector{Float64}
  ntasks >= 1 || throw(ArgumentError("ntasks must be at least 1, got $ntasks"))
  n = length(catastrophe)
  lambda = num(a, "operational.frequency")
  calm = Poisson(lambda)
  strained = Poisson(lambda * num(a, "operational.catastrophe_multiplier"))
  cost = operational_cost(a)
  out = zeros(n)
  function fill_rows!(rows)
    for i in rows
      out[i] = compound(operational_rng(seed, i), catastrophe[i] > 0 ? strained : calm, cost)
    end
  end
  in_tasks(fill_rows!, n, ntasks)
  out
end

# The generator of the link between one class's new business and its reserves.
reserve_link_rng(seed, class) =
  keyed_rng("CapitalModel.reserve_link seed=$(seed) class=$(class)")

# One reserve column per class: the one-year loss on that class's reserves.
# `gross` holds the classes' gross losses before inflation, property then
# liability; `f` is the year's inflation factor, or `nothing` without
# inflation. Link, then inflate, then value: each class's simulated rows of
# payments are paired with its gross loss by a Gaussian link of
# `link.reserve_<class>.rho` on the loss before inflation, then each row is
# valued with its year's surprise, less the opening reserve.
#
# `dy` is each year's change in the yield in points (`yield_changes`), or
# `nothing` without market risk. The second result is then the change in the
# value of both classes' linked rows when the yield moves by `dy`, at the
# year's surprise: negative when yields rise. It is `nothing` if `dy` is.
#
# `reserves` is the two classes' triangles, `(property, liability)`, as from
# `load_reserves`.
function reserve_columns(a::Assumptions, gross::AbstractMatrix, f; years::Integer,
                         seed::Integer, ntasks::Integer, dy = nothing, reserves)
  r = reserves
  g = discount_multiplier(a)
  c = num(a, "economy.inflation.carry_over")
  out = zeros(years, 2)
  h = dy === nothing ? nothing : [moved_multiplier(a, d) for d in dy]
  moved = dy === nothing ? nothing : zeros(years)
  for (j, (name, t)) in enumerate((("property", r.property), ("liability", r.liability)))
    rows = simulate_reserve(t; years = years, seed = seed, name = name, ntasks = ntasks)
    opening = discounted_value(expected_payments(t), 0.0, g, c)
    before = [discounted_value(view(rows, i, :), 0.0, g, c) for i in 1:years]
    s = link_scores(GaussianLink(num(a, "link.reserve_$(name).rho")), years,
                    reserve_link_rng(seed, name))
    idx = link_order(gross[:, j], before, s)
    for i in 1:years
      v = f === nothing ? before[idx[i]] :
          discounted_value(view(rows, idx[i], :), f[i] - 1, g, c)
      out[i, j] = v - opening
      if moved !== nothing
        si = f === nothing ? 0.0 : f[i] - 1
        moved[i] += discounted_value(view(rows, idx[i], :), si, g, c, h[i]) - v
      end
    end
  end
  out, moved
end

# ---------------------------------------------------------------------------
# One whole run: simulate, apply the cover, link the classes
# ---------------------------------------------------------------------------

"""
    parse_link(spec) -> Link

Read a link from text: `independent`, `gaussian:RHO`, `t:RHO:DF`,
`comonotone` or `countermonotone`. Throws an `ArgumentError` for anything else.
"""
function parse_link(spec::AbstractString)
  p = split(spec, ':')
  function number(s)
    v = tryparse(Float64, s)
    v === nothing && throw(ArgumentError("link $spec: $s is not a number"))
    v
  end
  if p == ["independent"]
    Independent()
  elseif p == ["comonotone"]
    Comonotone()
  elseif p == ["countermonotone"]
    Countermonotone()
  elseif length(p) == 2 && p[1] == "gaussian"
    GaussianLink(number(p[2]))
  elseif length(p) == 3 && p[1] == "t"
    TLink(number(p[2]), number(p[3]))
  else
    throw(ArgumentError("unknown link $spec: use independent, gaussian:RHO, t:RHO:DF, comonotone or countermonotone"))
  end
end

"""
    link_spec(link) -> String

The text that `parse_link` reads back as `link`, such as `gaussian:0.25`.
"""
link_spec(::Independent) = "independent"
link_spec(::Comonotone) = "comonotone"
link_spec(::Countermonotone) = "countermonotone"
link_spec(l::GaussianLink) = "gaussian:$(l.rho)"
link_spec(l::TLink) = "t:$(l.rho):$(l.df)"

"""
    assumed_link(a) -> Link

The link that the assumptions' `link.type`, `link.rho` and
`link.degrees_of_freedom` describe.
"""
function assumed_link(a::Assumptions)
  t = a["link.type"]
  t == "independent" ? Independent() :
  t == "comonotone" ? Comonotone() :
  t == "countermonotone" ? Countermonotone() :
  t == "gaussian" ? GaussianLink(num(a, "link.rho")) :
  t == "t" ? TLink(num(a, "link.rho"), num(a, "link.degrees_of_freedom")) :
  throw(ArgumentError("unknown link.type $t"))
end

"""
    net_premiums(a; cover = true) -> [property, liability]

Gross premium less the reinsurance premium, which only property pays. Without
the cover, net premium is gross premium.
"""
function net_premiums(a::Assumptions; cover::Bool = true)::Vector{Float64}
  p = num(a, "premium.property.gross") - (cover ? num(a, "reinsurance.property.premium") : 0.0)
  [p, num(a, "premium.liability.gross")]
end

"""
    column_premiums(a, classes; cover = true) -> Vector{Float64}

One net premium per column of `classes`, by name: `property` and `liability`
take theirs from `net_premiums`, and every other column takes 0. Throws an
`ArgumentError` if a name is repeated.
"""
function column_premiums(a::Assumptions, classes::AbstractVector{<:AbstractString};
                         cover::Bool = true)::Vector{Float64}
  allunique(classes) || throw(ArgumentError("column names must differ, got $(join(classes, ", "))"))
  p = net_premiums(a; cover = cover)
  [c == "property" ? p[1] : c == "liability" ? p[2] : 0.0 for c in classes]
end

# The inflation factor of new business less 1: with `w` a class's payment
# pattern (`payment_pattern`), a surprise `s` and a carry-over `c`, the sum over
# payment years t of w_t ((1 + s)(1 + s c)...(1 + s c^(t - 1)) - 1). It is
# exactly 0 when `s` is 0, and `s` (to rounding) when `c` is 0.
function new_business_excess(w::AbstractVector{<:Real}, s::Float64, c::Float64)
  m = 1.0
  e = 0.0
  for (t, x) in enumerate(w)
    m = carried(m, s, c, t)
    e += x * (m - 1)
  end
  e
end

# The column of `classes` named `name`. Throws an `ArgumentError` if no column
# or more than one has that name.
function class_column(classes::AbstractVector{<:AbstractString}, name::AbstractString)::Int
  k = findall(==(name), classes)
  isempty(k) && throw(ArgumentError("no column named $name in $(join(classes, ", "))"))
  length(k) == 1 || throw(ArgumentError("column $name appears $(length(k)) times in $(join(classes, ", "))"))
  only(k)
end

# The property cover: each year's recovery from the layer `l` on property's
# catastrophe loss, with property's net loss reduced by it in place. Property's
# column, in `catastrophe` and in `net` alike, is found by name in `classes`;
# the other columns are left alone. Returns the recoveries.
function apply_cover!(net::AbstractMatrix{Float64}, l::Layer, classes::AbstractVector{<:AbstractString},
                      catastrophe::AbstractMatrix{<:Real})::Vector{Float64}
  k = class_column(classes, "property")
  rec = recovery.(l, catastrophe[:, k])
  net[:, k] .-= rec
  rec
end

# The inflation of new business, in place, after the link: row i of both
# classes takes year i's surprise `f[i] - 1`, carried on at `c` a year over
# each class's payment pattern (`wp` for property, `wl` for liability; see
# `new_business_excess`). Property's gross and net losses take an added
# excess, its attritional and large loss in `losses` times the excess, so
# that its catastrophe loss and its recoveries are not inflated; liability's
# are multiplied by 1 plus the excess. Each class is found by name, in
# `losses.classes` and in `y.classes`. Property's rows in `losses` are taken
# as its rows in `y`: link_years moves only the second class's rows, and
# simulate_losses puts property first. Returns `y`.
function inflate_new_business!(y::Years, losses::Losses, f::AbstractVector{Float64}, c::Float64,
                               wp::AbstractVector{<:Real}, wl::AbstractVector{<:Real})::Years
  kp = class_column(losses.classes, "property")
  p = class_column(y.classes, "property")
  l = class_column(y.classes, "liability")
  extra = (losses.attritional[:, kp] .+ losses.large[:, kp]) .* [new_business_excess(wp, x - 1, c) for x in f]
  y.gross[:, p] .+= extra
  y.net[:, p] .+= extra
  ml = [1 + new_business_excess(wl, x - 1, c) for x in f]
  y.gross[:, l] .*= ml
  y.net[:, l] .*= ml
  y
end

# `y` with the further columns after its own, in this order, each left out
# when its argument is `nothing`: `reserve_property` and `reserve_liability`
# (the columns of `reserve`, property then liability, as `reserve_columns`
# gives them), `market_assets`, `market_reserves`, `default` and
# `operational`. Each has gross equal to net, except `default`, whose gross
# loss is 0 and whose net loss is `default`. Returns `y` itself if every
# argument is `nothing`.
function add_further_columns(y::Years; reserve = nothing, market_assets = nothing,
                             market_reserves = nothing, default = nothing,
                             operational = nothing)::Years
  names = copy(y.classes)
  gcols = Vector{Float64}[]
  ncols = Vector{Float64}[]
  add!(name, g, n) = (push!(names, name); push!(gcols, g); push!(ncols, n))
  if reserve !== nothing
    # No cover on old claims: gross equals net.
    for (j, c) in enumerate(("property", "liability"))
      add!("reserve_$c", reserve[:, j], reserve[:, j])
    end
  end
  market_assets === nothing || add!("market_assets", market_assets, market_assets)
  market_reserves === nothing || add!("market_reserves", market_reserves, market_reserves)
  default === nothing || add!("default", zeros(size(y.gross, 1)), default)
  operational === nothing || add!("operational", operational, operational)
  isempty(gcols) && return y
  Years(names, hcat(y.gross, gcols...), hcat(y.net, ncols...))
end

"""
    run_model(a; years, seed, link = <from a>, cover = true, ntasks = Threads.nthreads(),
              without = String[], reserves = load_reserves(a)) -> Years

One whole run. Simulate gross losses with `simulate_losses`, apply the
property `Layer` to each year's catastrophe loss (skipped if `cover` is
false), then pair the two classes' years with `link_years`, seeded from
`seed`. Liability buys no cover, so its net loss is its gross loss.

After the link, unless `"inflation"` is in `without`, each row's property
attritional and large losses and liability loss take that year's inflation
surprise, `s = f[i] - 1` with `f` from `inflation_factors`, carried on into
the later years in which the year's claims are paid, as for old claims. With
`w_t` the share of a class's claims paid in development year t
(`payment_pattern` of its triangle in `reserves`, whatever `without`
says) and `c` = `economy.inflation.carry_over`, the losses are multiplied by
m(s) = 1 + the sum over t of w_t ((1 + s)(1 + s c)...(1 + s c^(t - 1)) - 1).
With `c` 0 this is 1 + s. Catastrophe losses and recoveries are not inflated,
and no expected inflation or discounting is applied to new business. An
unknown name in `without` throws an `ArgumentError`.

Unless `"reserve"` is in `without`, two more columns follow the classes, named
`reserve_property` and `reserve_liability`. Each holds the one-year loss on
that class's reserves: the start-of-year value of the `simulate_reserve` row,
less that of the expected payments, each valued as `value_payments` values
payments (by `discounted_value`, with the same multiplier and carry-over).
Each row is linked to its class's gross loss before inflation by a Gaussian link of
`link.reserve_<class>.rho`, then valued with that year's inflation surprise
(`factor - 1`). Old claims have no cover, so gross equals net.

Unless `"market"` is in `without`, the yield moves each year by
`yield_changes` (with the year's surprise, or none without inflation), and
`market_assets` follows: the loss on the bonds, `bond_loss`. Unless
`"reserve"` is also in `without`, `market_reserves` follows that: the change
in the value of both classes' linked reserve rows when the yield moves, at the
year's surprise, so negative when yields rise. Both have gross equal to net.

Unless `"default"` is in `without`, `default` follows: the part of the year's
property recovery that the reinsurer never pays (`default_losses`). Its gross
loss is 0. Without the cover there is no recovery, so it is 0 too.

Unless `"operational"` is in `without`, `operational` follows: the year's
operational loss (`operational_losses`), with gross equal to net.

`without` takes `"inflation"`, `"reserve"`, `"market"`, `"default"` and
`"operational"`, and a
risk that is switched off has no column. The columns are, in order: `property`,
`liability`, `reserve_property`, `reserve_liability`, `market_assets`,
`market_reserves`, `default`, `operational`, each present only if its risks are on.

`reserves` is the two classes' triangles, `(property, liability)`, as
`load_reserves` returns them; it gives the reserve columns and the payment
patterns of new business. By default it is `load_reserves(a)`, read once per call.
"""
function run_model(a::Assumptions; years::Integer, seed::Integer,
                   link::Link = assumed_link(a), cover::Bool = true,
                   ntasks::Integer = Threads.nthreads(),
                   without::AbstractVector = String[],
                   reserves = load_reserves(a))::Years
  check_without(without)
  s = simulate_losses(a; years = years, seed = seed, ntasks = ntasks)
  gross = s.attritional .+ s.large .+ s.catastrophe
  net = copy(gross)
  # Property's catastrophe loss in each year, before the link. link_years
  # moves only the second class's rows and simulate_losses puts property
  # first, so these rows stay property's; recoveries and defaults use them.
  pcat = s.catastrophe[:, class_column(s.classes, "property")]
  rec = cover ? apply_cover!(net, Layer(num(a, "reinsurance.property.retention"),
                                        num(a, "reinsurance.property.limit")),
                             s.classes, s.catastrophe) :
                zeros(years)
  y = link_years(Years(copy(s.classes), gross, net), link; seed = seed)
  f = "inflation" in without ? nothing : inflation_factors(a; years = years, seed = seed, ntasks = ntasks)
  dy = "market" in without ? nothing : yield_changes(a, f; years = years, seed = seed, ntasks = ntasks)
  # Reserves are linked to the classes' gross losses before inflation, given
  # to reserve_columns as property then liability, found by name.
  res, moved = "reserve" in without ? (nothing, nothing) :
               reserve_columns(a, y.gross[:, [class_column(y.classes, "property"),
                                              class_column(y.classes, "liability")]], f;
                               years = years, seed = seed, ntasks = ntasks, dy = dy,
                               reserves = reserves)
  # Link first, then inflate.
  f === nothing || inflate_new_business!(y, s, f, num(a, "economy.inflation.carry_over"),
                                         payment_pattern(reserves.property),
                                         payment_pattern(reserves.liability))
  bonds = dy === nothing ? nothing : [bond_loss(a, d) for d in dy]
  dl = "default" in without ? nothing : default_losses(a, pcat, rec; seed = seed, ntasks = ntasks)
  op = "operational" in without ? nothing : operational_losses(a, pcat; seed = seed, ntasks = ntasks)
  add_further_columns(y; reserve = res, market_assets = bonds, market_reserves = moved,
                      default = dl, operational = op)
end
"""
    write_years(path, y::Years)

Write `y` in the layout that `read_years` reads: a header
`year,<class>_gross,<class>_net,...` and one row per simulated year, numbered
from 1. Each number is written in full, so reading it back gives the same
`Float64`.
"""
function write_years(path::AbstractString, y::Years)
  open(path, "w") do io
    print(io, "year")
    for c in y.classes
      print(io, ",", c, "_gross,", c, "_net")
    end
    println(io)
    for i in 1:size(y.gross, 1)
      print(io, i)
      for j in 1:length(y.classes)
        print(io, ",", y.gross[i, j], ",", y.net[i, j])
      end
      println(io)
    end
  end
  path
end

"""
    capital_summary(a, y; cover = true) -> Vector{Pair{String, Float64}}

The figures that `scripts/run_model.jl` prints, in order: net premium, the
99.5% VaR and TVaR of the total net loss, required capital on each measure,
the co-TVaR allocated capital of every column of `y` (`allocated_tvar995_<column>`),
then its spread VaR allocated capital (`allocated_var995_<column>`), each in the
order of `y.classes`, and the plan's and the model's loss ratios by class.
`y` may have any columns, in any order. Premiums go by column name (see
`column_premiums`): only `property` and `liability` take premium, so net
premium is the sum over the columns present.
"""
function capital_summary(a::Assumptions, y::Years; cover::Bool = true)
  p = CONFIDENCE
  premiums = column_premiums(a, y.classes; cover = cover)
  total = vec(sum(y.net; dims = 2))
  al = allocated_capital(y.net, premiums, p)
  av = allocated_var_capital(y.net, premiums, p)
  r = loss_ratios(a)
  vcat(["premium_net" => sum(premiums),
        "var995" => value_at_risk(total, p),
        "tvar995" => tail_value_at_risk(total, p),
        "required_capital_var995" => required_capital(total, sum(premiums), p; measure = :var),
        "required_capital_tvar995" => required_capital(total, sum(premiums), p)],
       ["allocated_tvar995_$(c)" => al[j] for (j, c) in enumerate(y.classes)],
       ["allocated_var995_$(c)" => av[j] for (j, c) in enumerate(y.classes)],
       ["plan_loss_ratio_property" => r.plan[1],
        "model_loss_ratio_property" => r.model[1],
        "plan_loss_ratio_liability" => r.plan[2],
        "model_loss_ratio_liability" => r.model[2]])
end

"""
    fixed(x, digits) -> String

`x` rounded to `digits` decimal places (halves away from zero) and written
with exactly that many, such as `fixed(24, 1) == "24.0"`.
"""
function fixed(x::Real, digits::Integer)
  isfinite(x) || return string(x)
  digits >= 0 || throw(ArgumentError("digits must be at least 0"))
  s = 10^digits
  r = round(Int, abs(x) * s, RoundNearestTiesAway)
  body = digits == 0 ? string(r) : string(div(r, s), ".", lpad(rem(r, s), digits, '0'))
  (x < 0 && r != 0 ? "-" : "") * body
end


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
`without` and `reserves` (read once, by default `load_reserves(a)`), and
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

end
