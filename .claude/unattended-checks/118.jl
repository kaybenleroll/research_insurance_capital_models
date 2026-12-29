# Proves #118. `118.jl static`: the five usage messages, a run with --link,
# --no-cover and --without, and a run_script call with a timeout are in test/.
# `118.jl 1` to `118.jl 5`: the tests fail when a script's output is wrong. Each
# script is wrapped, so the wrong output does not depend on how it is written.
# Each change is to one thing, so a test which compares only some rows, columns,
# lines or keys fails. A change to the run with --link, --no-cover and --without
# is made only when all three are given, so that the usage errors cannot catch it.
# Names the builder must use: run_script (from #118), its timeout passed as a
# keyword or a number.
include("kit.jl")
mode = ARGS[1]
if mode == "static"
  text = [s for (_, t) in testfiles() for s in strings(t)]
  for m in ("unknown link", "unknown risk", "unknown option", "needs a value", "--years must be at least 1")
    need(any(contains(m), text), "no test names the usage message \"", m, "\"")
  end
  need(!isempty(testnodes(x -> x isa Expr && x.head in (:tuple, :vect, :call) &&
                               all(in(x.args), ("--link", "--no-cover", "--without")))),
       "no run of a script with --link, --no-cover and --without together")
  signatures = [d.args[1] for d in testnodes(x -> fname(x) === :run_script)]
  timed = testnodes(x -> iscall(x, :run_script) && !any(s -> s === x || has(s, y -> y === x), signatures) &&
                         any(a -> a isa Real || (a isa Expr && a.head in (:kw, :parameters)), x.args[2:end]))
  need(!isempty(timed), "no test calls run_script with a timeout")
  keeps_assertions()
  exit(0)
end

column(i, j) = "for k in 2:length(L); f = split(L[k], ','); f[$i], f[$j] = f[$j], f[$i]; L[k] = join(f, ','); end"
# `line` is a Julia expression for a line number; up_ keeps the number of decimals.
bump(line, col) = "let k = $line, f = split(L[k], ','); f[$col] = up_(f[$col]); L[k] = join(f, ','); end"
double(rows) = "for k in $rows; f = split(L[k], ','); f[4] = up_(f[4], x -> 2x); L[k] = join(f, ','); end"
value(name) = "let k = findfirst(startswith(\"$name \"), L), f = split(L[k]); L[k] = f[1] * \" \" * up_(f[2]); end"
only_if(c, code) = "if $c\n$code\nend"
table = "\"--table\" in a"
combined = "all(in(a), (\"--link\", \"--no-cover\", \"--without\"))"
ignore(flag, n) = only_if(combined, "while (i = findfirst(==(\"$flag\"), a)) !== nothing; deleteat!(a, i:(i + $(n - 1))); end")
rewrite(key, v) = only_if(combined, """i = findfirst(==("--out"), a); p = joinpath(i === nothing ? "out" : a[i + 1], "run.toml")
  write(p, replace(read(p, String), r"(?m)^$key = .*\$" => "$key = $v"))""")
swap_range = """i = findfirst(startswith("var995_low "), L); j = findfirst(startswith("var995_high "), L)
  u, v = split(L[i])[2], split(L[j])[2]; L[i] = "var995_low " * v; L[j] = "var995_high " * u"""
years_csv = """i = findfirst(==("--out"), a); d = i === nothing ? "out" : a[i + 1]
  l = readlines(joinpath(d, "years.csv")); f = split(l[end], ','); f[2] = string(parse(Float64, f[2]) + 1)
  l[end] = join(f, ','); write(joinpath(d, "years.csv"), join(l, "\\n") * "\\n")"""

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
  "4" => [(M, "run_model.jl writes a wrong value in years.csv", "", years_csv),
          (M, "run_model.jl prints a wrong tvar995_high", "", value("tvar995_high")),
          (M, "run_model.jl prints a wrong model_loss_ratio_liability", "", value("model_loss_ratio_liability")),
          (R, "reserve_risk.jl prints a wrong ultimate formula_sd", "", double("3:2:length(L)"))],
  "5" => [(M, "run_model.jl writes a wrong `link` in run.toml", "", rewrite("link", "'rewritten'")),
          (M, "run_model.jl writes a wrong `cover` in run.toml", "", rewrite("cover", "true")),
          (M, "run_model.jl writes a wrong `without` in run.toml", "", rewrite("without", "[]")),
          (M, "run_model.jl ignores --link", ignore("--link", 2), "")])

root = instantiate(tree("HEAD"))
# The unchanged tests are run after the changes, not before: a check which fails
# then costs one run less. A failure of theirs for another reason is still seen.
push!(PASSED, root)
for (script, what, onargs, onlines) in mutants[mode]
  p = joinpath(root, "scripts", script)
  orig = replace(script, ".jl" => "_wrapped.jl")
  original = read(p, String)
  write(joinpath(root, "scripts", orig), original)
  write(p, """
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
  """)
  # The change must take effect: the wrapped script runs and its output differs.
  d = mktempdir()
  args = script == M ?
    ["--years", "500", "--seed", "1", "--link", "comonotone", "--no-cover", "--without", "market", "--out", d] :
    occursin("--table prints", what) ? ["--table"] : ["--years", "50", "--seed", "1"]
  written_(f) = read(joinpath(d, f), String)
  result(path) = (r = jl(root, path, args...); need(r.status == 0, what, ": ", tail_(r.err));
                  (r.out, script == M ? written_("years.csv") * written_("run.toml") : ""))
  need(result(p) != result(joinpath(root, "scripts", orig)), what, ": the wrapper changes nothing")
  write(joinpath(root, "scripts", orig), original)
  must_fail(root, "", what)
  write(p, original)
  rm(joinpath(root, "scripts", orig))
end
r = suite(root)
need(r.status == 0, "the tests do not pass before any change\n", tail_(r.out * r.err))
