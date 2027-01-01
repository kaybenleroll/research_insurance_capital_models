# Reserves in the model: valuing payments under inflation and yields, and each
# class's reserve column, linked to its new business.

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

# The value of `payments` (year t's falling mid-year t) with a surprise `s` and a
# carry-over `c`: year t's payment is multiplied by (1 + s)(1 + s c)...
# (1 + s c^(t - 1)) and by `discount(t)`, its expected inflation and discounting.
# The one loop behind both methods of `discounted_value`.
function sum_of_values(discount, payments::AbstractVector{<:Real}, s::Float64, c::Float64)
  m = 1.0
  v = 0.0
  for (t, x) in enumerate(payments)
    m = carried(m, s, c, t)
    v += x * m * discount(t)
  end
  v
end

# The value of `payments` with yearly multiplier `g` = (1 + expected inflation) /
# (1 + yield), a surprise `s` and a carry-over `c`.
discounted_value(payments::AbstractVector{<:Real}, s::Float64, g::Float64, c::Float64) =
  sum_of_values(t -> g^(t - 0.5), payments, s, c)

# As above, but with the yield moved from the end of the coming year: `h` =
# (1 + expected inflation) / (1 + new yield). Year 1's payment is discounted
# at the old yield for half a year, as before; year t's (t >= 2) at the old
# yield for the first year and at the new one for t - 1.5 years.
discounted_value(payments::AbstractVector{<:Real}, s::Float64, g::Float64, c::Float64, h::Float64) =
  sum_of_values(t -> t == 1 ? g^0.5 : g * h^(t - 1.5), payments, s, c)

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
#
# It returns both results, not one per function, because the revaluation by
# `dy` needs each linked row in the order the link put it and the values the
# loop computes for it; a second function would have to redo the link and the
# valuation, or take both from this one.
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
