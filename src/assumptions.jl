# Assumptions held as data: reading and checking data/assumptions.toml, and
# the expected losses and loss ratios that follow from it.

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

# A real number, not a Bool, that `possible` allows: the value rules whose bound
# a constructor also checks, so that the bound is written once, in `possible`.
real_and(possible::Function, v) = v isa Real && !(v isa Bool) && possible(v)

const AT_LEAST_0 = ValueRule(v -> real_within(v, 0, Inf; finite = true), ": value must be a number of at least 0")
const MINUS_1_TO_1 = ValueRule(v -> real_and(possible_rho, v), " must be a number between -1 and 1")
const ZERO_TO_1 = ValueRule(v -> real_within(v, 0, 1), " must be a number between 0 and 1")
# possible_tail is defined in src/Reserving.jl, included later: the rule looks it up when it is used.
const AT_LEAST_1 = ValueRule(v -> real_and(possible_tail, v), " must be a finite number of at least 1")
const AT_LEAST_0_1 = ValueRule(v -> real_and(possible_df, v), " must be a finite number of at least 0.1")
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

# The premium rules, the one place they are written: shared by check_premiums
# (so load_assumptions), net_premiums and loss_ratios, which also refuse values
# changed in memory after loading. A premium that is divided by must be a finite
# number above 0; a net premium a finite number of at least 0.
premium_to_divide_by(g::Real) = isfinite(g) && g > 0
possible_net_premium(p::Real) = isfinite(p) && p >= 0

# Throw an ArgumentError, naming `source` and the ids, unless the premiums fit
# together: each gross premium above 0 (loss_ratios divides by it), and the
# reinsurance premium no greater than the property gross premium (or the net
# premium of net_premiums would be negative). Each value has already passed its
# own rule. A cross-field check, like check_operational.
function check_premiums(a::Assumptions; source = "assumptions")
  for id in ("premium.property.gross", "premium.liability.gross")
    g = num(a, id)
    premium_to_divide_by(g) || throw(ArgumentError("$source: $id must be above 0, got $g"))
  end
  g = num(a, "premium.property.gross")
  r = num(a, "reinsurance.property.premium")
  possible_net_premium(g - r) || throw(ArgumentError("$source: reinsurance.property.premium ($r) must not be above premium.property.gross ($g)"))
  nothing
end

"""
    load_assumptions(path; bytes = nothing) -> Assumptions

Read a TOML file of `[[assumption]]` tables, each with `id`, `value`, `unit`,
`owner`, `reason`, `alternatives` (an array), `disproof` and `invented` (a
boolean). Plan loss ratios must also have `gap_reason`. Throws an
`ArgumentError` if an entry lacks a field, if an id is repeated, missing or
unknown, or if a value has the wrong type or is out of range, if a gross
premium is 0, if the reinsurance premium is above the property gross premium,
or if the operational costs do not fit together. With `bytes` (the contents of
the file, read earlier), those are parsed and `path` only names the file.
"""
function load_assumptions(path::AbstractString; bytes = nothing)::Assumptions
  # With `bytes`, parse those (as TOML.parsefile does, so errors name the file).
  # `copy`: String(v) would empty the caller's vector.
  parsed = bytes === nothing ? TOML.parsefile(path) :
    TOML.parse(TOML.Parser(String(copy(bytes)); filepath = abspath(path)))
  list = assumption_list(parsed, path)
  entries = Dict{String, Dict{String, Any}}()
  for (i, e) in enumerate(list)
    id = check_entry(e, i, keys(entries), path)
    check_value(id, e["value"], path)
    entries[id] = Dict{String, Any}(e)
  end
  check_complete(keys(entries), path)
  a = Assumptions(entries)
  check_operational(a; source = path)
  check_premiums(a; source = path)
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
reads a plan value (`docs/capital-models.md` section 10.1). Throws an
`ArgumentError` if a gross premium is 0, negative or not finite.
"""
function loss_ratios(a::Assumptions)
  ids = ("premium.property.gross", "premium.liability.gross")
  premium = [num(a, id) for id in ids]
  for (id, g) in zip(ids, premium)
    premium_to_divide_by(g) ||
      throw(ArgumentError("loss_ratios: $id must be a finite number above 0, got $g"))
  end
  (plan = [num(a, "plan.property.loss_ratio"), num(a, "plan.liability.loss_ratio")],
   model = expected_gross_losses(a) ./ premium)
end
