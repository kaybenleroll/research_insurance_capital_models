# Run the whole model once and store every simulated year.
#
#   julia --project=. scripts/run_model.jl [--years N] [--seed S] [--link SPEC]
#                                          [--no-cover] [--without LIST] [--out DIR]
#
# Writes DIR/years.csv (every simulated year, by class, gross and net) and
# DIR/run.toml (what is needed to repeat the run, with the SHA-256 of the
# assumptions and of the three reserve data files), and prints one `key value`
# line per figure, ending with a 95% range for the 99.5% VaR and TVaR from
# 10 seeds. Money is in GBP millions. See README.md.

using CapitalModel
using SHA: sha256
using TOML

const USAGE = """
usage: julia --project=. scripts/run_model.jl [--years N] [--seed S] [--link SPEC] [--no-cover] [--without LIST] [--out DIR]
  --years N    simulated years (default 100000)
  --seed S     seed (default 2026)
  --link SPEC  independent, gaussian:RHO, t:RHO:DF, comonotone or countermonotone
               (default: link.* in data/assumptions.toml)
  --no-cover   leave out the property catastrophe layer
  --without LIST  risks to leave out, separated by commas: inflation, reserve, market, default, operational
  --out DIR    output directory (default out)"""

function usage_error(msg)
  println(stderr, "run_model.jl: ", msg)
  println(stderr, USAGE)
  exit(2)
end

function parse_args(args)
  o = Dict{String, Any}("years" => 100_000, "seed" => 2026, "link" => nothing,
                        "cover" => true, "out" => "out",
                        "without" => String[])
  i = 1
  while i <= length(args)
    a = args[i]
    if a == "--no-cover"
      o["cover"] = false
      i += 1
      continue
    end
    a in ("--years", "--seed", "--link", "--without", "--out") || usage_error("unknown option $a")
    i < length(args) || usage_error("$a needs a value")
    v = args[i + 1]
    if a in ("--years", "--seed")
      n = tryparse(Int, v)
      n === nothing && usage_error("$a needs a whole number, got $v")
      a == "--years" && n < 1 && usage_error("--years must be at least 1")
      o[a[3:end]] = n
    elseif a == "--without"
      append!(o["without"], String.(split(v, ',')))
    else
      o[a[3:end]] = v
    end
    i += 2
  end
  o
end

function main(args)
  o = parse_args(args)
  path = joinpath(@__DIR__, "..", "data", "assumptions.toml")
  a = load_assumptions(path)
  link = try
    o["link"] === nothing ? CapitalModel.assumed_link(a) : CapitalModel.parse_link(o["link"])
  catch e
    e isa ArgumentError ? usage_error(e.msg) : rethrow()
  end
  try
    CapitalModel.check_without(o["without"])
  catch e
    e isa ArgumentError ? usage_error(e.msg) : rethrow()
  end
  w = unique(o["without"])
  # The reserves are read once, for the run and for the range.
  reserves = load_reserves(a)
  y = run_model(a; years = o["years"], seed = o["seed"], link = link, cover = o["cover"],
                without = w, reserves = reserves)
  mkpath(o["out"])
  write_years(joinpath(o["out"], "years.csv"), y)
  env(k) = (v = get(ENV, k, ""); isempty(v) ? "unknown" : v)
  meta = Dict{String, Any}(
    "years" => o["years"],
    "seed" => o["seed"],
    "link" => CapitalModel.link_spec(link),
    "cover" => o["cover"],
    "without" => w,
    "julia_version" => string(VERSION),
    "code_version" => env("CODE_VERSION"),
    "image" => env("IMAGE"),
    "assumptions_sha256" => bytes2hex(sha256(read(path))),
  )
  # The reserve data files, read by load_reserves.
  for p in CapitalModel.reserve_files()
    meta[first(splitext(basename(p))) * "_sha256"] = bytes2hex(sha256(read(p)))
  end
  open(io -> TOML.print(io, meta; sorted = true), joinpath(o["out"], "run.toml"), "w")
  for (k, v) in CapitalModel.capital_summary(a, y; cover = o["cover"])
    println(k, " ", CapitalModel.fixed(v, 3))
  end
  # Simulation error: a 95% range from 10 runs, at seeds seed to seed + 9.
  r = simulation_range(a; years = o["years"], seed = o["seed"], link = link, cover = o["cover"],
                       without = w, reserves = reserves)
  for (k, v) in ("var995_low" => r.var995[1], "var995_high" => r.var995[2],
                 "tvar995_low" => r.tvar995[1], "tvar995_high" => r.tvar995[2])
    println(k, " ", CapitalModel.fixed(v, 3))
  end
end

main(ARGS)
