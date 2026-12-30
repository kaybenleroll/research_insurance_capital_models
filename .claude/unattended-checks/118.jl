# Proves #118. Every mode first needs the five usage messages in test/, so that
# a tree without them fails at once. `118.jl static`: a run with --link,
# --no-cover and --without, and a run_script call with a timeout are in test/.
# `118.jl 1` to `118.jl 5`: the tests fail when a script's output is wrong. Each
# script is wrapped, so the wrong output does not depend on how it is written.
# Each change is to one thing, so a test which compares only some rows, columns,
# lines or keys fails. Every row of the two tables and every key of the summary
# of run_model.jl is changed. The testsets which run a script are run first, a
# few mutants at a time (kit.jl). A change to the run with --link, --no-cover and --without
# is made only when all three are given, so that the usage errors cannot catch it.
# `118.jl static` also: run_script has a default timeout and kills, and the
# testset of the timed call looks at the status. Each of the five usage errors of
# run_model.jl must be asserted with status 2 and `usage:`: the tests must fail
# when that one error exits 1, prints no `usage:` or gives another message (the
# other two scripts have no usage error in the issue's list).
# Names the builder must use: run_script (from #118), its timeout passed as a
# keyword or a number.
include("kit.jl")
include("testsets_ast.jl")
mode = ARGS[1]
text = [s for (_, t) in testfiles() for s in strings(t)]
for m in ("unknown link", "unknown risk", "unknown option", "needs a value", "--years must be at least 1")
  need(any(contains(m), text), "no test names the usage message \"", m, "\"")
end
if mode == "static"
  need(!isempty(testnodes(x -> x isa Expr && x.head in (:tuple, :vect, :call) &&
                               all(in(x.args), ("--link", "--no-cover", "--without")))),
       "no run of a script with --link, --no-cover and --without together")
  signatures = [d.args[1] for d in testnodes(x -> fname(x) === :run_script)]
  timed = testnodes(x -> iscall(x, :run_script) && !any(s -> has(s, y -> y == x), signatures) &&
                         any(a -> a isa Real || (a isa Expr && a.head in (:kw, :parameters)), x.args[2:end]))
  need(!isempty(timed), "no test calls run_script with a timeout")
  runner = helpers_where(d -> has(d, y -> iscall(y, :kill)))
  need(:run_script in runner, "run_script kills no process")
  need(any(d -> has(d, y -> y isa Expr && y.head in (:kw, :parameters)), signatures),
       "run_script has no default timeout")
  status(x) = any(n -> names_(x, n), (:status, :exitcode, :termsignal, :success))
  need(any(s -> has(s, y -> any(t -> t == y, timed)) && !isempty(allnodes(s, x -> istestmacro(x) && status(x))),
           [s for (_, t) in testfiles() for s in testsets(t)]),
       "no testset with a timed run_script call asserts its status")
  keeps_assertions()
  exit(0)
end

column(i, j) = "for k in 2:length(L); f = split(L[k], ','); f[$i], f[$j] = f[$j], f[$i]; L[k] = join(f, ','); end"
# `line` is a Julia expression for a line number; up_ keeps the number of decimals.
bump(line, col) = "let k = $line, f = split(L[k], ','); f[$col] = up_(f[$col]); L[k] = join(f, ','); end"
double(rows) = "for k in $rows; f = split(L[k], ','); f[4] = up_(f[4], x -> 2x); L[k] = join(f, ','); end"
# A run without the key is left as it is.
value(name) = "let k = findfirst(startswith(\"$name \"), L)\n  if k !== nothing; f = split(L[k]); L[k] = f[1] * \" \" * up_(f[2]); end\nend"
only_if(c, code) = "if $c\n$code\nend"
table = "\"--table\" in a"
combined = "all(in(a), (\"--link\", \"--no-cover\", \"--without\"))"
ignore(flag, n) = only_if(combined, "while (i = findfirst(==(\"$flag\"), a)) !== nothing; deleteat!(a, i:(i + $(n - 1))); end")
rewrite(key, v) = only_if(combined, """i = findfirst(==("--out"), a); p = joinpath(i === nothing ? "out" : a[i + 1], "run.toml")
  write(p, replace(read(p, String), r"(?m)^$key = .*\$" => "$key = $v"))""")
swap_range = """i = findfirst(startswith("var995_low "), L); j = findfirst(startswith("var995_high "), L)
  u, v = split(L[i])[2], split(L[j])[2]; L[i] = "var995_low " * v; L[j] = "var995_high " * u"""
# `row` is a Julia expression for a line of years.csv, `l`.
years_csv(row, col) = """i = findfirst(==("--out"), a); d = i === nothing ? "out" : a[i + 1]
  l = readlines(joinpath(d, "years.csv")); k = $row; f = split(l[k], ','); f[$col] = string(parse(Float64, f[$col]) + 1)
  l[k] = join(f, ','); write(joinpath(d, "years.csv"), join(l, "\\n") * "\\n")"""

# (script, what is wrong, change to the arguments, change to the output lines L)
# The first of each group is one which the tests of BASE do not catch.
C, R, M = "compare_links.jl", "reserve_risk.jl", "run_model.jl"
mutants = Dict(
  "1" => [(C, "compare_links.jl --table prints a wrong independent_mean row", "",
           only_if(table, bump("findfirst(startswith(\"independent_mean,\"), L)", 3))),
          (C, "compare_links.jl swaps its two capital columns", "", column(4, 5)),
          (C, "compare_links.jl prints a wrong simulated row, --table aside", "", only_if("!($table)", bump(9, 6))),
          (R, "reserve_risk.jl swaps simulated_sd and simulated_mean", "", column(5, 6))],
  "2" => [(M, "run_model.jl swaps var995_low and var995_high", "", swap_range),
          (M, "run_model.jl ignores --no-cover", ignore("--no-cover", 1), ""),
          (M, "run_model.jl ignores --without", ignore("--without", 2), ""),
          (M, "run_model.jl prints a wrong var995 with --link, --no-cover and --without", "",
           only_if(combined, value("var995")))],
  "3" => [(R, "reserve_risk.jl prints a wrong simulated_sd", "", bump(5, 5)),
          (R, "reserve_risk.jl prints a wrong simulated_mean", "", bump(6, 6)),
          (R, "reserve_risk.jl prints a wrong var995", "", bump("length(L)", 7)),
          (R, "reserve_risk.jl prints a wrong one_year formula_sd", "", double("2:2:length(L)"))],
  "4" => [(M, "run_model.jl writes a wrong value in years.csv", "", years_csv("length(l)", 2)),
          (M, "run_model.jl prints a wrong tvar995_high", "", value("tvar995_high")),
          (M, "run_model.jl prints a wrong model_loss_ratio_liability", "", value("model_loss_ratio_liability")),
          (R, "reserve_risk.jl prints a wrong ultimate formula_sd", "", double("3:2:length(L)"))],
  "5" => [(M, "run_model.jl writes a wrong `link` in run.toml", "", rewrite("link", "'rewritten'")),
          (M, "run_model.jl writes a wrong `cover` in run.toml", "", rewrite("cover", "true")),
          (M, "run_model.jl writes a wrong `without` in run.toml", "", rewrite("without", "[]")),
          (M, "run_model.jl ignores --link", ignore("--link", 2), "")])

# The five usage errors of run_model.jl: (arguments, message)
usages = Dict("1" => (["--link", "bad"], "unknown link"), "2" => (["--without", "nope"], "unknown risk"),
              "3" => (["--bogus"], "unknown option"), "4" => (["--years"], "needs a value"),
              "5" => (["--years", "0"], "--years must be at least 1"))

# The keys of the summary of run_model.jl which no mutant above changes. The
# columns are those of BASE (unchanged.jl).
columns = ["property", "liability", "reserve_property", "reserve_liability", "market_assets", "market_reserves",
           "default", "operational"]
keys_ = [["premium_net", "var995", "tvar995", "required_capital_var995", "required_capital_tvar995"];
         ["allocated_$(m)995_$c" for m in ("tvar", "var") for c in columns];
         ["plan_loss_ratio_property", "model_loss_ratio_property", "plan_loss_ratio_liability"]]
# Every other row of compare_links.jl and of reserve_risk.jl, one figure each, so
# that a test which compares only some rows fails; the figure moves along the
# columns from row to row. Then each of the other keys, a few keys of the run with
# --link, --no-cover and --without, and two more cells of years.csv. All are dealt
# out over the five modes.
rows_ = [[(C, "compare_links.jl --table prints a wrong figure in line $k", "", only_if(table, bump(k, 3 + k % 5)))
          for k in (3, 5)];
         [(C, "compare_links.jl prints a wrong figure in line $k", "", only_if("!($table)", bump(k, 3 + k % 5)))
          for k in 2:16 if k != 9];
         [(R, "reserve_risk.jl prints a wrong figure in line $k", "", bump(k, c)) for (k, c) in ((2, 6), (3, 7), (4, 5))];
         (M, "run_model.jl prints a wrong tvar995_low", "", value("tvar995_low"));
         [(M, "run_model.jl prints a wrong $k", "", value(k)) for k in keys_];
         [(M, "run_model.jl prints a wrong $k with --link, --no-cover and --without", "", only_if(combined, value(k)))
          for k in ("tvar995", "allocated_var995_liability", "var995_low")];
         [(M, "run_model.jl writes a wrong value in years.csv, line $row, column $col", "", years_csv(row, col))
          for (row, col) in (("2", 3), ("div(length(l), 2)", 5))]]
append!(mutants[mode], rows_[parse(Int, mode):5:end])

root = instantiate(tree("HEAD"))
list = Any[]
for (script, what, onargs, onlines) in mutants[mode]
  orig = wrapped_name(script)
  text = """
  let a = ARGS
    $onargs
  end
  const CAPTURE_ = tempname()
  open(CAPTURE_, "w") do io
    redirect_stdout(io) do
      # The script may guard main(ARGS) on PROGRAM_FILE.
      Core.eval(Base, :(PROGRAM_FILE = \$(joinpath(@__DIR__, "$orig"))))
      include(joinpath(@__DIR__, "$orig"))
    end
  end
  up_(s, f = x -> x + 1) =
    CapitalModel.fixed(f(parse(Float64, s)), occursin('.', s) ? length(s) - findfirst('.', s) : 0)
  let a = ARGS, L = String.(split(chomp(read(CAPTURE_, String)), '\\n'))
    $onlines
    println(join(L, '\\n'))
  end
  """
  # The change must take effect: the wrapped script runs and its output differs.
  function effect(r_)
    d = mktempdir()
    # --link, --no-cover and --without only for a mutant made when all are given.
    extra = occursin(combined, onargs * onlines) ? ["--link", "comonotone", "--no-cover", "--without", "market"] : String[]
    args = script == M ? vcat(["--years", "500", "--seed", "1"], extra, ["--out", d]) :
      occursin("--table prints", what) ? ["--table"] : ["--years", "50", "--seed", "1"]
    written_(f) = read(joinpath(d, f), String)
    function result(f)
      r = jl(r_, joinpath(r_, "scripts", f), args...)
      r.status == 0 || return "failed: " * tail_(r.err)
      (r.out, script == M ? written_("years.csv") * written_("run.toml") : "")
    end
    changed, plain = result(script), result(orig)
    changed isa String || plain isa String ? "$what: $(changed isa String ? changed : plain)" :
      changed != plain ? nothing : "$what: the wrapper changes nothing"
  end
  push!(list, (script, text, effect, what))
end
args, message = usages[mode]
only_it = "if s == 2 && occursin($(repr(message)), e)\n    "
push!(list, run_mutant(M, only_it * "s = 1\n  end", args, "run_model.jl exits 1, not 2, for " * message))
push!(list, run_mutant(M, only_it * "e = replace(e, \"usage:\" => \"\")\n  end", args,
                       "run_model.jl prints no `usage:` for " * message))
push!(list, run_mutant(M, only_it * "e = replace(e, $(repr(message)) => \"bad argument\")\n  end", args,
                       "run_model.jl gives another message for " * message))
script_mutants(root, list; workers = 8)
