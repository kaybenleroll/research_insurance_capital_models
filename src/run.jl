# One whole run: the risks that can be switched off, the link and premiums, the
# steps of `run_model`, and `run_model` itself.

# The risks that `without` can switch off. Each risk is wired by hand in
# `run_model` and `add_further_columns`, not through a registry: the five differ
# in shape (inflation has no column of its own, market has two, reserve feeds
# `market_reserves`, default needs the cover's recoveries), their seeds and the
# column order are fixed by the output, and no further risk is planned. A new
# risk would need its own step, its name here and a test of where its column goes.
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
the cover, net premium is gross premium. Throws an `ArgumentError` if a net
premium would be negative or not finite, as from assumptions changed after
`load_assumptions` (which refuses such a file); a net premium of 0 is allowed.
"""
function net_premiums(a::Assumptions; cover::Bool = true)::Vector{Float64}
  p = [num(a, "premium.property.gross") - (cover ? num(a, "reinsurance.property.premium") : 0.0),
       num(a, "premium.liability.gross")]
  for (class, v) in zip(("property", "liability"), p)
    possible_net_premium(v) ||
      throw(ArgumentError("net_premiums: the $class net premium must be a finite number of at least 0, got $v"))
  end
  p
end

"""
    column_premiums(a, classes; cover = true) -> Vector{Float64}

One net premium per column of `classes`, by name: `property` and `liability`
take theirs from `net_premiums`, and every other column takes 0. Throws an
`ArgumentError` if a name is repeated, or if
`net_premiums` refuses the premiums.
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
# simulate_losses puts property first. Returns `y`. run_model checks that order
# with check_property_first; this function does not, so that it can be tested
# with the classes in any order.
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

# Throw an ArgumentError unless property is the first of `classes`, the column
# that link_years leaves in place. run_model applies property's catastrophe
# losses, recoveries, defaults and operational losses, and (through
# inflate_new_business!) its attritional and large losses, all taken from
# before the link, row by row to the linked years; that is right only while
# the link moves the other class's rows and not property's.
function check_property_first(classes::AbstractVector{<:AbstractString})
  class_column(classes, "property") == 1 ||
    throw(ArgumentError("property must be the first class, the one link_years leaves in place, got $(join(classes, ", "))"))
  nothing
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

# run_model stays one function: each step is already its own function
# (simulate_losses, apply_cover!, link_years, inflation_factors, yield_changes,
# reserve_columns, inflate_new_business!, default_losses, operational_losses,
# add_further_columns), and what is left is their order (link, then inflate),
# the seeds they share and the column order, which read best in one place;
# splitting it would pass the same values between more functions.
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
patterns of new business. By default it is `load_reserves(a)`, read once per
call: it reads the triangles from the repository's data directory (`DATA_DIR`),
not from beside the file that `a` was loaded from.

Throws an `ArgumentError` unless property is the first class of
`simulate_losses`, the column that `link_years` leaves in place.
"""
function run_model(a::Assumptions; years::Integer, seed::Integer,
                   link::Link = assumed_link(a), cover::Bool = true,
                   ntasks::Integer = Threads.nthreads(),
                   without::AbstractVector = String[],
                   reserves = load_reserves(a))::Years
  check_without(without)
  s = simulate_losses(a; years = years, seed = seed, ntasks = ntasks)
  check_property_first(s.classes)
  gross = s.attritional .+ s.large .+ s.catastrophe
  net = copy(gross)
  # Property's catastrophe loss in each year, before the link. link_years
  # moves only the second class's rows and property is the first class
  # (checked above), so these rows stay property's; recoveries and defaults use them.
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
