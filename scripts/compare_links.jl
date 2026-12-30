# Compare required capital, and its split by class, when only the link
# between the classes changes. The model runs with every risk but premium
# risk switched off (those listed in CapitalModel.RISKS: inflation, reserves,
# market, default and operational), so that only the link changes; its
# figures therefore differ from those of run_model.jl.
#
#   julia --project=. scripts/compare_links.jl --table
#   julia --project=. scripts/compare_links.jl [--years N] [--seed S]
#
# Prints CSV to standard output. `property` and `liability` are allocated
# capital, each class's share less its net premium: co-TVaR for the tvar rows
# and spread VaR for the var995 rows. `*_standalone` is the same measure of
# that class's own net loss, with no premium deducted. Money is in GBP
# millions, to one decimal. See README.md.

using CapitalModel

const USAGE = """
usage: julia --project=. scripts/compare_links.jl --table
       julia --project=. scripts/compare_links.jl [--years N] [--seed S]
  --table    the twenty-year table of data/twenty_years.csv, measure tvar90
  --years N  simulated years per link (default 100000)
  --seed S   seed (default 2026)"""

const HEADER = "link,measure,required_capital,property,liability,property_standalone,liability_standalone"

function usage_error(msg)
  println(stderr, "compare_links.jl: ", msg)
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
  o = Dict{String, Any}("table" => false, "years" => 100_000, "seed" => 2026)
  given = String[]
  i = 1
  while i <= length(args)
    a = args[i]
    if a == "--table"
      o["table"] = true
      i += 1
      continue
    end
    a in ("--years", "--seed") || usage_error("unknown option $a")
    i < length(args) || usage_error("$a needs a value")
    n = tryparse(Int, args[i + 1])
    n === nothing && usage_error("$a needs a whole number, got $(args[i + 1])")
    a == "--years" && n < 1 && usage_error("--years must be at least 1")
    o[a[3:end]] = n
    push!(given, a)
    i += 2
  end
  o["table"] && !isempty(given) &&
    usage_error("--table takes no $(join(unique(given), " or ")): --table and [--years N] [--seed S] are alternatives")
  o
end

f1(x) = CapitalModel.fixed(x, 1)

# One CSV row.
row(link, measure, required, alloc, standalone) =
  join([link, measure, f1(required),
        f1(alloc[1]), f1(alloc[2]),
        f1(standalone[1]), f1(standalone[2])], ",")

# The net premiums of the worked example of section 1.2, property then liability.
# Deliberately fixed, not read from data/assumptions.toml: the table reproduces
# that example, so it must not change when the assumptions do.
const TABLE_PREMIUMS = [50.0, 40.0]

# The twenty years of section 1.2, at 90%, with the net premiums above.
function table_rows()
  y = read_years(joinpath(CapitalModel.DATA_DIR, "twenty_years.csv"))
  premiums = TABLE_PREMIUMS
  p = 0.9
  figures(net) = (required_capital(vec(sum(net; dims = 2)), sum(premiums), p),
                  allocated_capital(net, premiums, p))
  standalone = [tail_value_at_risk(y.net[:, j], p) for j in 1:2]
  out = String[]
  k, al = figures(y.net)
  push!(out, row("table", "tvar90", k, al, standalone))
  k, al = figures(link_years(y, Countermonotone(); seed = 1).net)
  push!(out, row("countermonotone", "tvar90", k, al, standalone))
  # The average over 20,000 independent pairings, seeds 1 to 20,000
  n = 20_000
  ks = 0.0
  als = zeros(2)
  for s in 1:n
    k, al = figures(link_years(y, Independent(); seed = s).net)
    ks += k
    als .+= al
  end
  push!(out, row("independent_mean", "tvar90", ks / n, als ./ n, standalone))
  k, al = figures(link_years(y, Comonotone(); seed = 1).net)
  push!(out, row("comonotone", "tvar90", k, al, standalone))
  out
end

# One run of the model per link, each read at three measures.
function model_rows(years, seed)
  a = load_assumptions(joinpath(CapitalModel.DATA_DIR, "assumptions.toml"))
  premiums = CapitalModel.net_premiums(a)
  out = String[]
  for spec in ("countermonotone", "independent", "gaussian:0.25", "t:0.25:5", "comonotone")
    y = run_model(a; years = years, seed = seed, link = CapitalModel.parse_link(spec),
                  without = copy(CapitalModel.RISKS))
    @assert y.classes == ["property", "liability"]
    total = vec(sum(y.net; dims = 2))
    for (measure, p) in (("tvar90", 0.9), ("tvar995", CapitalModel.CONFIDENCE))
      push!(out, row(spec, measure, required_capital(total, sum(premiums), p),
                     allocated_capital(y.net, premiums, p),
                     [tail_value_at_risk(y.net[:, j], p) for j in 1:2]))
    end
    push!(out, row(spec, "var995",
                   required_capital(total, sum(premiums), CapitalModel.CONFIDENCE; measure = :var),
                   allocated_var_capital(y.net, premiums, CapitalModel.CONFIDENCE),
                   [value_at_risk(y.net[:, j], CapitalModel.CONFIDENCE) for j in 1:2]))
  end
  out
end

function main(args)
  o = parse_args(args)
  rows = o["table"] ? table_rows() : model_rows(o["years"], o["seed"])
  println(HEADER)
  foreach(println, rows)
end

main(ARGS)
