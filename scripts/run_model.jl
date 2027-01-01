# Run the whole model once and store every simulated year.
#
#   julia --project=. scripts/run_model.jl [--years N] [--seed S] [--link SPEC]
#                                          [--no-cover] [--without LIST] [--out DIR]
#
# Writes DIR/years.csv (every simulated year, by class, gross and net) and
# DIR/run.toml (what is needed to repeat the run, with the SHA-256 of the
# assumptions and of the three reserve data files), and prints one `key value`
# line per figure, ending with a 95% range for the 99.5% VaR and TVaR from
# 10 seeds. --out is created and checked to be writable, with any years.csv and
# run.toml already in it, before anything is simulated, and the hashes are of
# the bytes the run read. Money is in GBP millions. See README.md.

using CapitalModel
using TOML

const USAGE = """
usage: julia --project=. scripts/run_model.jl [--years N] [--seed S] [--link SPEC] [--no-cover] [--without LIST] [--out DIR]
  --years N    simulated years (default 100000)
  --seed S     seed (default 2026)
  --link SPEC  independent, gaussian:RHO, t:RHO:DF, comonotone or countermonotone
               (default: link.* in data/assumptions.toml)
  --no-cover   leave out the property catastrophe layer
  --without LIST  risks to leave out, separated by commas: inflation, reserve, market, default, operational
  --out DIR    output directory (default out); write ./--x for a name that starts with --"""

function usage_error(msg)
  println(stderr, "run_model.jl: ", msg)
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
      # An option here means that DIR was left out. Taken as the directory, it
      # would not be applied, and the run would be of the wrong case.
      a == "--out" && startswith(v, "--") && usage_error("--out needs a directory, got $v")
      o[a[3:end]] = v
    end
    i += 2
  end
  o
end

# The files written in --out.
const YEARS_FILE, META_FILE = "years.csv", "run.toml"

# A bad --out must not lose a finished run, so it is made and tried before
# anything is simulated: create it, then make and remove a file in it. An
# output file already there is opened for appending, which needs the same
# permission as writing it but does not truncate it.
function check_out(dir)
  try
    mkpath(dir)
    p, io = mktemp(dir; cleanup = false)
    close(io)
    rm(p)
    for f in (YEARS_FILE, META_FILE)
      q = joinpath(dir, f)
      ispath(q) && close(open(q, "a"))
    end
  catch e
    e isa Base.IOError || e isa SystemError || rethrow()
    println(stderr, "run_model.jl: --out ", dir, " is not a directory that can be written: ",
            sprint(showerror, e))
    exit(1)
  end
end

# What is needed to repeat the run, as written to run.toml.
function run_meta(o, link, w, hashes)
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
  )
  merge!(meta, hashes)
end

# Prints the summary, then the ends of the 95% ranges, which simulation_range
# works out by running the model 10 more times. The call stays here, not in
# main (issue #144): moving it would gain little, as the comment at the call
# and the script's header already say what it runs.
function print_summary(a, y, o, link, w, reserves)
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

function main(args)
  o = parse_args(args)
  # Each data file is read once: the figures and the hashes come from the same bytes.
  d = CapitalModel.load_run_data(CapitalModel.DATA_DIR)
  a = d.assumptions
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
  check_out(o["out"])
  y = run_model(a; years = o["years"], seed = o["seed"], link = link, cover = o["cover"],
                without = w, reserves = d.reserves)
  write_years(joinpath(o["out"], YEARS_FILE), y)
  open(io -> TOML.print(io, run_meta(o, link, w, d.hashes); sorted = true), joinpath(o["out"], META_FILE), "w")
  print_summary(a, y, o, link, w, d.reserves)
end

main(ARGS)
