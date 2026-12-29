# Proves #118. `118.jl static`: the five usage messages, a run with --link,
# --no-cover and --without, and a run_script call with a timeout are in test/.
# `118.jl 1` to `118.jl 5`: the tests fail when a script's output is wrong. Each
# script is wrapped, so the wrong output does not depend on how it is written.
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
bump(row, col) = "f = split(L[$row], ','); f[$col] = string(parse(Float64, f[$col]) + 1); L[$row] = join(f, ',')"
drop(flag, n) = "i = findfirst(==(\"$flag\"), a); i === nothing || deleteat!(a, i:(i + $(n - 1)))"
swap_range = """i = findfirst(startswith("var995_low "), L); j = findfirst(startswith("var995_high "), L)
  u, v = split(L[i])[2], split(L[j])[2]; L[i] = "var995_low " * v; L[j] = "var995_high " * u"""
years_csv = """i = findfirst(==("--out"), a); d = i === nothing ? "out" : a[i + 1]
  l = readlines(joinpath(d, "years.csv")); f = split(l[end], ','); f[2] = string(parse(Float64, f[2]) + 1)
  l[end] = join(f, ','); write(joinpath(d, "years.csv"), join(l, "\\n") * "\\n")"""
summary = """i = findfirst(startswith("tvar995 "), L); L[i] = "tvar995 " * string(parse(Float64, split(L[i])[2]) + 1)"""

# (script, what is wrong, change to the arguments, change to the output lines L)
mutants = Dict(
  "1" => [("compare_links.jl", "compare_links.jl swaps its two capital columns", "", column(4, 5)),
          ("reserve_risk.jl", "reserve_risk.jl swaps simulated_sd and simulated_mean", "", column(5, 6))],
  "2" => [("run_model.jl", "run_model.jl swaps var995_low and var995_high", "", swap_range),
          ("run_model.jl", "run_model.jl ignores --no-cover", "filter!(!=(\"--no-cover\"), a)", "")],
  "3" => [("run_model.jl", "run_model.jl writes a wrong value in years.csv", "", years_csv),
          ("compare_links.jl", "compare_links.jl prints a wrong last figure", "", bump("end", "end"))],
  "4" => [("run_model.jl", "run_model.jl ignores --link", drop("--link", 2), ""),
          ("reserve_risk.jl", "reserve_risk.jl prints a wrong var995", "", bump("end", 7))],
  "5" => [("run_model.jl", "run_model.jl prints a wrong tvar995", "", summary),
          ("reserve_risk.jl", "reserve_risk.jl prints a wrong formula_sd", "", bump(2, 4))])

root = instantiate(tree("HEAD"))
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
  let a = ARGS, L = String.(split(chomp(read(CAPTURE_, String)), '\\n'))
    $onlines
    println(join(L, '\\n'))
  end
  """)
  # The change must take effect: the wrapped script runs and its output differs.
  d = mktempdir()
  args = script == "run_model.jl" ?
    ["--years", "500", "--seed", "1", "--link", "comonotone", "--no-cover", "--without", "market", "--out", d] :
    ["--years", "50", "--seed", "1"]
  result(path) = (r = jl(root, path, args...); need(r.status == 0, what, ": ", tail_(r.err));
                  (r.out, script == "run_model.jl" ? read(joinpath(d, "years.csv"), String) : ""))
  need(result(p) != result(joinpath(root, "scripts", orig)), what, ": the wrapper changes nothing")
  write(joinpath(root, "scripts", orig), original)
  wrapper = read(p, String)
  write(p, original)
  if !(root in PASSED)
    r = suite(root)
    need(r.status == 0, "the tests do not pass before any change\n", tail_(r.out * r.err))
    push!(PASSED, root)
  end
  write(p, wrapper)
  must_fail(root, "", what)
  write(p, original)
  rm(joinpath(root, "scripts", orig))
end
