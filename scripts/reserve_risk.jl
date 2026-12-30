# Reserve risk of each class's old claims, by formula and by simulation.
#
#   julia --project=. scripts/reserve_risk.jl [--years N] [--seed S]
#
# Prints CSV to standard output, one row per class and view: the opening
# reserve, the formula's standard error (Merz-Wuthrich over one year, Mack to
# ultimate), and the simulated loss's standard deviation, mean and 99.5% VaR,
# the loss being the simulated outcome less the opening reserve. `together`
# adds the two classes, taken as independent. Money is in GBP millions, to
# three decimals. See README.md.

using CapitalModel

const USAGE = """
usage: julia --project=. scripts/reserve_risk.jl [--years N] [--seed S]
  --years N  simulated years (default 100000)
  --seed S   seed (default 2026)"""

const HEADER = "class,view,reserve,formula_sd,simulated_sd,simulated_mean,var995"

function usage_error(msg)
  println(stderr, "reserve_risk.jl: ", msg)
  println(stderr, USAGE)
  exit(2)
end

# Each script parses its own options, on purpose: the options differ (only
# run_model.jl has --link, --no-cover, --without and --out; only
# compare_links.jl has --table) and so does the --years minimum (reserve_risk.jl
# needs 2 for a sample standard deviation), so a shared parser would need a
# flag per difference, and each script reads as a whole. The defaults 100000
# and 2026 are repeated with them.
function parse_args(args)
  o = Dict{String, Int}("years" => 100_000, "seed" => 2026)
  i = 1
  while i <= length(args)
    a = args[i]
    a in ("--years", "--seed") || usage_error("unknown option $a")
    i < length(args) || usage_error("$a needs a value")
    n = tryparse(Int, args[i + 1])
    n === nothing && usage_error("$a needs a whole number, got $(args[i + 1])")
    a == "--years" && n < 2 && usage_error("--years must be at least 2")
    o[a[3:end]] = n
    i += 2
  end
  o
end

mean(x) = sum(x) / length(x)
sd(x) = sqrt(sum(abs2, x .- mean(x)) / (length(x) - 1))

function main(args)
  o = parse_args(args)
  a = load_assumptions(joinpath(CapitalModel.DATA_DIR, "assumptions.toml"))
  r = load_reserves(a; dir = CapitalModel.DATA_DIR)
  rows = Tuple{String, String, Float64, Float64, Vector{Float64}}[]
  one_total = zeros(o["years"])
  ult_total = zeros(o["years"])
  reserve_total = 0.0
  one_sd2 = 0.0
  ult_sd2 = 0.0
  for (name, t) in (("property", r.property), ("liability", r.liability))
    k = (years = o["years"], seed = o["seed"], name = name)
    reserve = sum(chain_ladder(t).reserves)
    one = vec(sum(simulate_reserve(t; k...); dims = 2)) .- reserve
    ult = simulate_ultimate(t; k...) .- reserve
    s1 = merz_wuthrich_errors(t).total
    su = mack_errors(t).total
    push!(rows, (name, "one_year", reserve, s1, one))
    push!(rows, (name, "ultimate", reserve, su, ult))
    one_total .+= one
    ult_total .+= ult
    reserve_total += reserve
    one_sd2 += s1^2
    ult_sd2 += su^2
  end
  # Independent classes: the variances add.
  push!(rows, ("together", "one_year", reserve_total, sqrt(one_sd2), one_total))
  push!(rows, ("together", "ultimate", reserve_total, sqrt(ult_sd2), ult_total))
  println(HEADER)
  f(x) = CapitalModel.fixed(x, 3)
  for (c, v, res, fsd, x) in rows
    println(join([c, v, f(res), f(fsd), f(sd(x)), f(mean(x)), f(value_at_risk(x, CapitalModel.CONFIDENCE))], ","))
  end
end

main(ARGS)
