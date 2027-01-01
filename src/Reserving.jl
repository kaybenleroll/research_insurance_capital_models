# Reserve risk (docs/capital-models.md section 6.4 and Appendix A). Included by
# src/CapitalModel.jl, after `keyed_rng`, `rand_gamma`, `in_tasks` and `Assumptions`.

# ---------------------------------------------------------------------------
# Triangles and the chain ladder (Appendix A.1)
# ---------------------------------------------------------------------------

"""
    Triangle(paid; tail = 1.0, latest_origin_year = nothing)

A claims triangle of cumulative payments. Row `i` is an origin year (oldest
first) and column `k` a development year. `paid` must be square, of at least
two rows, with a positive finite number in every known cell (`i + k <= n + 1`)
and `NaN` in every other. `tail` (at least 1) is the factor from the last
column to ultimate; its payment is made in one lump the year after the last
column. `latest_origin_year` is the calendar year of the last row, which is
also that of the latest diagonal, or `nothing` when it is not known (a
triangle built from a matrix); `read_triangle` sets it. Throws an
`ArgumentError` otherwise.
"""
struct Triangle
  paid::Matrix{Float64}
  tail::Float64
  latest_origin_year::Union{Int, Nothing}
  function Triangle(paid::AbstractMatrix{<:Real}; tail::Real = 1.0,
                    latest_origin_year::Union{Integer, Nothing} = nothing)
    n = size(paid, 1)
    size(paid, 2) == n ||
      throw(ArgumentError("a triangle must be square, got $(size(paid, 1)) by $(size(paid, 2))"))
    n >= 2 || throw(ArgumentError("a triangle needs at least two origin years, got $n"))
    check_tail(tail)
    p = Matrix{Float64}(paid)
    for i in 1:n, k in 1:n
      if i + k <= n + 1
        (isfinite(p[i, k]) && p[i, k] > 0) ||
          throw(ArgumentError("cell ($i, $k) must be a positive number, got $(p[i, k])"))
      else
        isnan(p[i, k]) || throw(ArgumentError("cell ($i, $k) is in the future and must be NaN"))
      end
    end
    new(p, Float64(tail), latest_origin_year)
  end
end

# The tail factor's rule, the one place it is written: `check_tail` (so `Triangle`
# and `read_triangle`) and the value rule of reserve.liability.tail_factor in
# src/assumptions.jl both use it.
possible_tail(tail::Real) = isfinite(tail) && tail >= 1

check_tail(tail::Real) = possible_tail(tail) ||
  throw(ArgumentError("tail must be a finite number of at least 1, got $tail"))

"""
    read_triangle(path; tail = 1.0, bytes = nothing) -> Triangle

Read a table whose header is exactly `origin_year,paid_1,...,paid_n` (column
`k + 1` is named `paid_k`; another name or order is refused) and one row per
origin year; an empty field is a cell not yet known. Lines starting with `#`,
and empty lines, are skipped. The origin years must be whole numbers, oldest
first, each one more than the last; the latest is kept as `latest_origin_year`.
Every error about the file starts with `path`; a bad `tail` (it comes from the
assumptions) is refused without it. With `bytes` (the contents of the file, read
earlier), those bytes are parsed and `path` only names the file.
"""
function read_triangle(path::AbstractString; tail::Real = 1.0, bytes = nothing)::Triangle
  check_tail(tail)   # from the assumptions, not the file: its error names no file
  lines = data_lines(path; comments = true, bytes = bytes)
  isempty(lines) && throw(ArgumentError("$path is empty"))
  header = strip.(split(lines[1][2], ','))
  header[1] == "origin_year" ||
    throw(ArgumentError("$path: line $(lines[1][1]): the header must start with origin_year"))
  nc = length(header) - 1
  # Columns are read by position, so each must carry its name: column k + 1 is paid_k.
  for k in 1:nc
    header[k + 1] == "paid_$k" ||
      throw(ArgumentError("$path: line $(lines[1][1]): column $(k + 1) of the header must be paid_$k, got \"$(header[k + 1])\""))
  end
  nr = length(lines) - 1
  m = fill(NaN, nr, nc)
  years = Int[]
  for i in 1:nr
    ln, l = lines[i + 1]
    f = strip.(split(l, ','))
    length(f) == nc + 1 ||
      throw(ArgumentError("$path: line $ln has $(length(f)) fields, expected $(nc + 1)"))
    year = parse_cell(Int, path, ln, 1, "origin_year", f[1])
    if !isempty(years)
      prev = years[end]
      year == prev && throw(ArgumentError("$path: line $ln repeats origin year $year"))
      year < prev &&
        throw(ArgumentError("$path: line $ln: origin year $year comes after $prev; the years must be oldest first"))
      year == prev + 1 ||
        throw(ArgumentError("$path: line $ln: origin year $year follows $prev; the years must be consecutive"))
    end
    push!(years, year)
    for k in 1:nc
      isempty(f[k + 1]) || (m[i, k] = parse_cell(Float64, path, ln, k + 1, header[k + 1], f[k + 1]))
    end
  end
  try
    Triangle(m; tail = tail, latest_origin_year = isempty(years) ? nothing : years[end])
  catch e
    e isa ArgumentError || rethrow()
    throw(ArgumentError("$path: $(e.msg)"))
  end
end

# The latest known amount of origin year i, in column n + 1 - i.
latest(t::Triangle, i::Integer) = t.paid[i, size(t.paid, 1) + 1 - i]

# Chain ladder factors of the n-column table p, and their denominators S_k, from
# every row in which both columns are known (p may hold one diagonal more than
# a triangle).
function cl_factors(p::AbstractMatrix{Float64})
  n = size(p, 2)
  f = zeros(n - 1)
  s = zeros(n - 1)
  for k in 1:(n - 1)
    num = 0.0
    den = 0.0
    for i in 1:size(p, 1)
      (isnan(p[i, k]) || isnan(p[i, k + 1])) && continue
      num += p[i, k + 1]
      den += p[i, k]
    end
    f[k] = num / den
    s[k] = den
  end
  f, s
end

"""
    chain_ladder(t) -> (factors, reserves, ultimates)

The chain ladder (Appendix A.1): `factors[k]` takes column `k` to `k + 1`;
`ultimates[i]` is origin year `i`'s latest amount times the remaining factors
and the tail; `reserves[i]` is its ultimate less its latest amount. The oldest
year's reserve is 0 unless there is a tail.
"""
function chain_ladder(t::Triangle)
  n = size(t.paid, 1)
  f, _ = cl_factors(t.paid)
  ult = [latest(t, i) * prod(f[(n + 1 - i):(n - 1)]; init = 1.0) * t.tail for i in 1:n]
  (factors = f, reserves = ult .- [latest(t, i) for i in 1:n], ultimates = ult)
end

"""
    expected_payments(t) -> Vector{Float64}

The chain ladder's expected payments in each future calendar year, the first
being the coming year: `n - 1` years, or `n` with a tail above 1, whose lump for
origin year `i` falls in year `i`. They add up to the total reserve.
"""
function expected_payments(t::Triangle)::Vector{Float64}
  n = size(t.paid, 1)
  f, _ = cl_factors(t.paid)
  out = zeros(future_years(t))
  for i in 1:n
    add_payments!(out, t, f, i, latest(t, i), n + 1 - i)
  end
  out
end

# Add to `out[j]`, the payments of future calendar year `j`, those of origin year
# `i` as it develops by the factors `f` from amount `c` in column `k0`: the step
# from column `k` to `k + 1` is paid in year `k + i - n`; then, with a tail
# above 1, the tail lump in year `i`. The one place this rule is written, for
# `expected_payments` and `simulate_reserve`, whose reserve columns value the
# one against the other.
function add_payments!(out::AbstractVector{Float64}, t::Triangle, f::AbstractVector{Float64},
                       i::Int, c::Float64, k0::Int)
  n = size(t.paid, 1)
  for k in k0:(n - 1)
    out[k + i - n] += c * (f[k] - 1)
    c *= f[k]
  end
  t.tail > 1 && (out[i] += c * (t.tail - 1))
  out
end

"""
    payment_pattern(t) -> Vector{Float64}

The share of an origin year's ultimate paid in each development year, from the
chain ladder of `t`: with `f = chain_ladder(t).factors`, C_1 = 1 and
C_(k+1) = C_k f_k, then one more term, the last C times `t.tail`, if the tail
is above 1. With U the last C, the shares are C_1 / U and (C_k - C_(k-1)) / U.
They add up to 1: `n` shares for an `n`-column triangle, or `n + 1` with a tail.
"""
function payment_pattern(t::Triangle)::Vector{Float64}
  cum = [1.0]
  for x in chain_ladder(t).factors
    push!(cum, cum[end] * x)
  end
  t.tail > 1 && push!(cum, cum[end] * t.tail)
  diff([0.0; cum]) ./ cum[end]
end

# ---------------------------------------------------------------------------
# Mack and Merz-Wuthrich (Appendix A.2 and A.3)
# ---------------------------------------------------------------------------

# Factors, their denominators S_k and Mack's variances sigma_k^2. The last
# variance follows Mack's rule (Appendix A.2). Needs four origin years.
function mack_parameters(t::Triangle)
  n = size(t.paid, 1)
  n >= 4 || throw(ArgumentError("the error formulas need at least four origin years, got $n"))
  f, s = cl_factors(t.paid)
  s2 = zeros(n - 1)
  for k in 1:(n - 2)
    v = 0.0
    for i in 1:(n - k)
      c = t.paid[i, k]
      v += c * (t.paid[i, k + 1] / c - f[k])^2
    end
    s2[k] = v / (n - k - 1)
  end
  s2[n - 1] = s2[n - 3] > 0 ? min(s2[n - 2]^2 / s2[n - 3], s2[n - 3], s2[n - 2]) : 0.0
  f, s, s2
end

# q of the tail step: the last variance over the tail squared, or 0 with no tail.
tail_q(t::Triangle, s2) = t.tail > 1 ? s2[end] / t.tail^2 : 0.0

"""
    mack_errors(t) -> (by_year, total)

Mack's standard error of the reserve to ultimate (Appendix A.2), by origin year
and in total. With a tail above 1, its payment varies with the last column's
variance and has no estimation error: `q / C` is added to each origin year's
process part, `q` being the last variance over the tail squared and `C` the
amount at the last column. Throws an `ArgumentError` for fewer than four origin
years.
"""
function mack_errors(t::Triangle)
  reserve_errors(t) do p
    n = p.n
    mse = zeros(n)
    est = zeros(n)                     # estimation part, shared between years
    for i in 1:n
      c = latest(t, i)
      proc = 0.0
      for k in (n + 1 - i):(n - 1)
        proc += p.q[k] / c
        est[i] += p.q[k] / p.s[k]
        c *= p.f[k]
      end
      proc += p.qt / c                 # c is now the amount at the last column
      mse[i] = p.u[i]^2 * (proc + est[i])
    end
    mse, est
  end
end

"""
    merz_wuthrich_errors(t) -> (by_year, total)

Merz and Wuthrich's standard error of the one-year claims development result
(Appendix A.3), by origin year and in total. The tail adds `q / C` (see
`mack_errors`) only to the oldest year, the one whose next step is the tail.
Throws an `ArgumentError` for fewer than four origin years.
"""
function merz_wuthrich_errors(t::Triangle)
  reserve_errors(t) do p
    n = p.n
    splus = [p.s[k] + t.paid[n + 1 - k, k] for k in 1:(n - 1)]
    mse = zeros(n)
    e = zeros(n)
    mse[1] = p.u[1]^2 * p.qt / latest(t, 1)
    for i in 2:n
      a = n + 1 - i
      e[i] = p.q[a] / p.s[a]
      for k in (a + 1):(n - 1)
        e[i] += t.paid[n + 1 - k, k] / splus[k] * p.q[k] / p.s[k]
      end
      mse[i] = p.u[i]^2 * (p.q[a] / latest(t, i) + e[i])
    end
    mse, e
  end
end

# What the two error formulas share: Mack's parameters, q_k = sigma_k^2 / f_k^2,
# the tail's q (`tail_q`) and the ultimates, given to `parts`, which returns each
# origin year's mean squared error and its estimation part e; then the total,
# which adds 2 u_i u_j e_i for every pair of years i < j, and the square roots.
function reserve_errors(parts::Function, t::Triangle)
  n = size(t.paid, 1)
  f, s, s2 = mack_parameters(t)
  p = (n = n, f = f, s = s, q = s2 ./ f .^ 2, qt = tail_q(t, s2), u = chain_ladder(t).ultimates)
  mse, e = parts(p)
  total = sum(mse)
  for i in 1:(n - 1), j in (i + 1):n
    total += 2 * p.u[i] * p.u[j] * e[i]
  end
  (by_year = sqrt.(mse), total = sqrt(total))
end

# ---------------------------------------------------------------------------
# One year on: add the next diagonal and re-estimate (section 6.4)
# ---------------------------------------------------------------------------

# The triangle with `next` added as one more diagonal, refitted. Returns each
# origin year's new ultimate and the new factors. The oldest year's next amount
# is final (its tail, if any, has been paid). The tail factor is kept.
function reestimate(t::Triangle, next::AbstractVector{<:Real})
  n = size(t.paid, 1)
  length(next) == n ||
    throw(ArgumentError("need one next amount per origin year ($n), got $(length(next))"))
  p = copy(t.paid)
  for i in 2:n
    p[i, n + 2 - i] = next[i]
  end
  f, _ = cl_factors(p)
  ult = zeros(n)
  ult[1] = next[1]
  for i in 2:n
    ult[i] = next[i] * prod(f[(n + 2 - i):(n - 1)]; init = 1.0) * t.tail
  end
  ult, f
end

"""
    one_year_result(t, next) -> (loss,)

The one-year result of section 6.4. `next` holds each origin year's cumulative
amount one year on (for the oldest year, its final amount, including any tail
payment). The new diagonal is added to `t`, the factors are refitted with the
tail kept, and the years are projected again. `loss[i]` is origin year `i`'s
new ultimate less its old: positive when the estimate rises.
"""
function one_year_result(t::Triangle, next::AbstractVector{<:Real})
  u, _ = reestimate(t, next)
  (loss = u .- chain_ladder(t).ultimates,)
end

# ---------------------------------------------------------------------------
# Our triangles, restated to today's prices
# ---------------------------------------------------------------------------

# Calendar year => claims inflation rate, from a file with the header
# `calendar_year,rate`. A cell that is not a number, a repeated year, and a rate
# that is not finite or is -1 or less, and a file with no rate below the
# header are refused, naming the file and line.
# With `bytes` (the file's contents, read earlier), those are parsed and `path`
# only names the file.
function read_rates(path::AbstractString; bytes = nothing)::Dict{Int, Float64}
  lines = data_lines(path; comments = true, bytes = bytes)
  # A file with no header line has no line number to give.
  isempty(lines) && throw(ArgumentError("$path: the header must be calendar_year,rate"))
  strip.(split(lines[1][2], ',')) == ["calendar_year", "rate"] ||
    throw(ArgumentError("$path: line $(lines[1][1]): the header must be calendar_year,rate"))
  r = Dict{Int, Float64}()
  for (ln, l) in lines[2:end]
    f = strip.(split(l, ','))
    length(f) == 2 || throw(ArgumentError("$path: line $ln has $(length(f)) fields, expected 2"))
    year = parse_cell(Int, path, ln, 1, "calendar_year", f[1])
    rate = parse_cell(Float64, path, ln, 2, "rate", f[2])
    haskey(r, year) && throw(ArgumentError("$path: line $ln repeats calendar year $year"))
    (isfinite(rate) && rate > -1) ||
      throw(ArgumentError("$path: line $ln: the rate must be a finite number above -1, got $(f[2])"))
    r[year] = rate
  end
  isempty(r) && throw(ArgumentError("$path: there are no rates below the header"))
  r
end

"""
    restate(t, rates) -> Triangle

`t` with every past payment restated to prices at the valuation date. The
latest diagonal is calendar year `latest_year = maximum(keys(rates))`, which
must be `t.latest_origin_year` when `t` has one; cell `(i, k)` was paid in
calendar year `latest_year + i + k - n - 1`. Each yearly (not cumulative)
payment is multiplied by `(1 + rate in its year)^0.5` and by `1 + rate` of
every later year up to `latest_year`, then added up again. The tail and the
latest origin year are kept. Throws an `ArgumentError` unless `rates` ends in
the triangle's latest origin year (when it has one) and has every calendar
year from `latest_year - n + 1` to `latest_year`.
"""
function restate(t::Triangle, rates::AbstractDict{<:Integer, <:Real})::Triangle
  n = size(t.paid, 1)
  latest_year = maximum(keys(rates))
  t.latest_origin_year === nothing || t.latest_origin_year == latest_year ||
    throw(ArgumentError("the rates end in calendar year $latest_year, but the triangle's " *
                        "latest origin year is $(t.latest_origin_year)"))
  all(year -> haskey(rates, year), (latest_year - n + 1):latest_year) ||
    throw(ArgumentError("need a rate for every calendar year from $(latest_year - n + 1) to $latest_year"))
  factor(year) = sqrt(1 + rates[year]) * prod((1 + rates[d] for d in (year + 1):latest_year); init = 1.0)
  p = fill(NaN, n, n)
  for i in 1:n
    cum = 0.0
    for k in 1:(n + 1 - i)
      paid = t.paid[i, k] - (k > 1 ? t.paid[i, k - 1] : 0.0)
      cum += paid * factor(latest_year + i + k - n - 1)
      p[i, k] = cum
    end
  end
  Triangle(p; tail = t.tail, latest_origin_year = t.latest_origin_year)
end

# The one definition of the repository's data directory: the default of
# `reserve_files` and `load_reserves`, and the directory the scripts and the
# precompile workload read.
const DATA_DIR = joinpath(@__DIR__, "..", "data")

# The reserve data files that `load_reserves` reads from `dir`: the one place
# their names are written. scripts/run_model.jl records the SHA-256 of each.
reserve_files(dir::AbstractString = DATA_DIR) =
  (rates = joinpath(dir, "claims_inflation.csv"),
   property = joinpath(dir, "triangle_property.csv"),
   liability = joinpath(dir, "triangle_liability.csv"))

"""
    load_reserves(a; dir = <the repository's data directory>, bytes = nothing) -> (property, liability)

Each class's claims triangle, `triangle_property.csv` and
`triangle_liability.csv`, restated by `claims_inflation.csv` (see `restate`).
Property has no tail; liability's is `reserve.liability.tail_factor`. The
files are those of `reserve_files(dir)`. `bytes`, if given, is a NamedTuple
`(rates, property, liability)` of the contents of those files, read earlier; they
are parsed instead of the files. A refusal of `restate` is rethrown as an
`ArgumentError` whose message starts with the paths of the rates file and of the
triangle file concerned.
"""
function load_reserves(a::Assumptions; dir::AbstractString = DATA_DIR, bytes = nothing)
  f = reserve_files(dir)
  b = bytes === nothing ? (rates = nothing, property = nothing, liability = nothing) : bytes
  r = read_rates(f.rates; bytes = b.rates)
  p = read_triangle(f.property; bytes = b.property)
  l = read_triangle(f.liability; tail = num(a, "reserve.liability.tail_factor"), bytes = b.liability)
  (property = restated(p, r, f.rates, f.property), liability = restated(l, r, f.rates, f.liability))
end

# `restate(t, rates)`, with a refusal rethrown prefixed by the rates file and the
# triangle file it concerns, so that a table and a triangle that end in
# different years, or a missing rate, name the files to look at.
function restated(t::Triangle, rates::AbstractDict, rates_path::AbstractString,
                  triangle_path::AbstractString)::Triangle
  try
    restate(t, rates)
  catch e
    e isa ArgumentError || rethrow()
    throw(ArgumentError("$rates_path and $triangle_path: $(e.msg)"))
  end
end

# load_run_data stays in this file, beside DATA_DIR, reserve_files and
# load_reserves, which it calls (issue #143): it is about 20 lines, and moving it
# and DATA_DIR to a file of their own would change no behaviour.
"""
    load_run_data(dir = DATA_DIR) -> (assumptions, reserves, hashes)

Read `dir/assumptions.toml` and the reserve data files of `reserve_files(dir)`
once each, take the SHA-256 of the bytes read, and parse those same bytes, so
that a file changed during a run cannot be given a hash that does not match
the figures. `hashes` maps `assumptions_sha256` and `<file name without
extension>_sha256` of each reserve file to the hex digest: the keys that
scripts/run_model.jl writes to run.toml. A `restate` refusal passes through
`load_reserves`, so its message names the rates file and the triangle file.
"""
function load_run_data(dir::AbstractString = DATA_DIR)
  path = joinpath(dir, "assumptions.toml")
  text = read(path)
  files = reserve_files(dir)
  bytes = map(read, files)
  hashes = Dict{String, String}("assumptions_sha256" => bytes2hex(sha256(text)))
  for (p, b) in zip(files, bytes)
    hashes[first(splitext(basename(p))) * "_sha256"] = bytes2hex(sha256(b))
  end
  a = load_assumptions(path; bytes = text)
  (assumptions = a, reserves = load_reserves(a; dir = dir, bytes = bytes), hashes = hashes)
end

# ---------------------------------------------------------------------------
# The bootstrap of Mack's model: actuary in the box (section 6.4, Appendix A.4)
# ---------------------------------------------------------------------------

# What every simulated year of a triangle shares: Mack's parameters and the
# pool of scaled residuals, bias-adjusted and with their mean taken off.
function bootstrap_setup(t::Triangle)
  n = size(t.paid, 1)
  f, s, s2 = mack_parameters(t)
  pool = Float64[]
  for k in 1:(n - 2)
    s2[k] > 0 || continue
    for i in 1:(n - k)
      c = t.paid[i, k]
      push!(pool, sqrt((n - k) / (n - k - 1)) * sqrt(c) * (t.paid[i, k + 1] / c - f[k]) / sqrt(s2[k]))
    end
  end
  isempty(pool) && throw(ArgumentError("the triangle has no scatter to resample"))
  pool .-= sum(pool) / length(pool)
  (n = n, f = f, s = s, s2 = s2, pool = pool)
end

# The generator for one (seed, class, simulated year) of the reserve bootstrap.
reserve_rng(seed, name, year) =
  keyed_rng("CapitalModel.simulate_reserve seed=$(seed) class=$(name) year=$(year)")

# A gamma draw with the given mean and variance. When the variance or the mean
# is not positive, no draw is made: the mean itself is returned, except that a
# negative mean is returned as 0 (resampled_factors can give a negative factor).
function gamma_draw(rng, mean::Float64, var::Float64)
  (mean > 0 && var > 0) || return max(mean, 0.0)
  rand_gamma(rng, mean^2 / var) * (var / mean)
end

# Resampled factors: each past individual factor is replaced by
# f_k + r* sigma_k / sqrt(C_ik), with r* drawn from the pool, and the factors
# refitted with the original weights. Draws column by column, oldest row first.
function resampled_factors(rng, t::Triangle, b)
  fs = similar(b.f)
  for k in 1:(b.n - 1)
    z = 0.0
    for i in 1:(b.n - k)
      z += sqrt(t.paid[i, k]) * b.pool[rand(rng, 1:length(b.pool))]
    end
    fs[k] = b.f[k] + sqrt(b.s2[k]) * z / b.s[k]
  end
  fs
end

# One step of origin year i from amount c in column k (k = n is the tail
# step): the next cumulative amount.
function next_amount(rng, t::Triangle, b, fs, c::Float64, k::Int)
  if k < b.n
    gamma_draw(rng, fs[k] * c, b.s2[k] * c)
  else
    t.tail > 1 ? c + gamma_draw(rng, (t.tail - 1) * c, b.s2[end] * c) : c
  end
end

# Number of future calendar years of a triangle: n - 1, and one more for a tail.
future_years(t::Triangle) = size(t.paid, 1) - 1 + (t.tail > 1)

"""
    simulate_reserve(t; years, seed, name, ntasks = Threads.nthreads()) -> Matrix{Float64}

One-year results by re-reserving, bootstrapping Mack's model (section 6.4,
Appendix A.4). Row `y` is simulated year `y`; column 1 holds next year's
payments, and column `j > 1` the payments then expected in future year `j`,
re-estimated. A row's total less the opening reserve is that year's one-year
loss. Each simulated year: resample the scaled residuals (bias-adjusted, mean
taken off) to get new factors; draw next year's cumulative amounts, and the
tail payment, from gamma distributions with Mack's mean and variance; add that
diagonal to the original triangle, refit and project, with the tail kept.
Each (seed, `name`, simulated year) has its own generator, so the result does
not depend on `ntasks` or on the number of threads.
"""
function simulate_reserve(t::Triangle; years::Integer, seed::Integer, name::AbstractString,
                          ntasks::Integer = Threads.nthreads())::Matrix{Float64}
  years >= 0 || throw(ArgumentError("years must be at least 0, got $years"))
  b = bootstrap_setup(t)
  n = b.n
  out = zeros(years, future_years(t))
  function fill_rows!(rows)
    next = zeros(n)
    for y in rows
      rng = reserve_rng(seed, name, y)
      fs = resampled_factors(rng, t, b)
      for i in 1:n
        next[i] = next_amount(rng, t, b, fs, latest(t, i), n + 1 - i)
        out[y, 1] += next[i] - latest(t, i)
      end
      _, fn = reestimate(t, next)
      # The oldest year (i = 1) is left out: its tail, if any, is in next year's payment.
      row = view(out, y, :)
      for i in 2:n
        add_payments!(row, t, fn, i, next[i], n + 2 - i)
      end
    end
  end
  in_tasks(fill_rows!, years, ntasks)
  out
end

"""
    simulate_ultimate(t; years, seed, name, ntasks = Threads.nthreads()) -> Vector{Float64}

Total future payments of each simulated year, run to the end by the same
bootstrap as `simulate_reserve` (with the same generator, so next year's
payments are the same), drawing every later year from Mack's model with the
resampled factors and then the tail.
"""
function simulate_ultimate(t::Triangle; years::Integer, seed::Integer, name::AbstractString,
                           ntasks::Integer = Threads.nthreads())::Vector{Float64}
  years >= 0 || throw(ArgumentError("years must be at least 0, got $years"))
  b = bootstrap_setup(t)
  n = b.n
  out = zeros(years)
  function fill_rows!(rows)
    c = zeros(n)
    for y in rows
      rng = reserve_rng(seed, name, y)
      fs = resampled_factors(rng, t, b)
      for i in 1:n
        c[i] = latest(t, i)
      end
      # Calendar year by calendar year; origin year i is in column n + j - i
      # before the step of future year j.
      for j in 1:future_years(t), i in 1:n
        k = n + j - i
        k <= n || continue
        c[i] = next_amount(rng, t, b, fs, c[i], k)
      end
      out[y] = sum(c[i] - latest(t, i) for i in 1:n)
    end
  end
  in_tasks(fill_rows!, years, ntasks)
  out
end
