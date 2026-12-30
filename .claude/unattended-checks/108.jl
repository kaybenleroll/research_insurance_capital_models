# Proves #108: the placement and tail lump are written once, expected_payments
# uses future_years, the covariance loop and the ntasks message appear once, and
# payments and error formulas give the same numbers as BASE, tails included. Both
# payment functions use one new helper, both error formulas use one new function
# for their setup, and the ntasks message is in in_tasks.
# Names the builder must use: in_tasks, expected_payments, future_years,
# simulate_reserve, mack_errors, merz_wuthrich_errors, mack_parameters.
include("kit.jl")
using CapitalModel
src = [nodoc(parsed(f)) for f in files("src")]
count_(p) = sum(t -> length(allnodes(t, p)), src)
flat(x) = x isa Expr && x.head === :call && x.args[1] === :* ? reduce(vcat, map(flat, x.args[2:end])) : Any[x]
is_minus1(x, p) = x isa Expr && x.head === :call && x.args[1] === :- && length(x.args) == 3 && x.args[3] === 1 && p(x.args[2])
adds(p) = count_(x -> x isa Expr && x.head in (:+=, Symbol(".+=")) && any(p, flat(x.args[2])))
n = adds(f -> is_minus1(f, a -> a isa Expr && a.head === :ref))
need(n <= 1, "the placement `+= c * (f[k] - 1)` is written ", n, " times")
n = adds(f -> is_minus1(f, a -> a isa Expr && a.head === :. && a.args[end] == QuoteNode(:tail)))
need(n <= 1, "the tail lump `+= c * (t.tail - 1)` is written ", n, " times")
n = count_(x -> x isa Expr && x.head === :call && x.args[1] === :* && any(in((2, 2.0)), flat(x)) &&
                count(a -> a isa Expr && a.head === :ref, flat(x)) >= 2 &&
                !any(a -> a !== x && a isa Expr && a.head === :call && a.args[1] === :* && any(in((2, 2.0)), flat(a)) &&
                          count(b -> b isa Expr && b.head === :ref, flat(a)) >= 2, x.args[2:end]))
need(n <= 1, "the covariance term 2 u[i] u[j] ... is written ", n, " times")
n = count(contains("ntasks must be at least 1"), [s for t in src for s in strings(t)])
need(n == 1, "the ntasks message appears ", n, " times in src/")

D = defs("src")
reached = union((called(d) for d in D[:expected_payments])...)
for f in collect(reached)
  haskey(D, f) && foreach(x -> union!(reached, called(x)), D[f])
end
need(:future_years in reached, "expected_payments does not use future_years")

# The functions of src/ which `f` mentions, and those which they mention.
function reach(f, seen = Set{Symbol}())
  for d in D[f], g in keys(D)
    g !== f && !(g in seen) && names_(d.args[2], g) && (push!(seen, g); reach(g, seen))
  end
  seen
end
new = new_functions()
need(!isempty(intersect(new, reach(:expected_payments), reach(:simulate_reserve))) ||
     :expected_payments in reach(:simulate_reserve),
     "expected_payments and simulate_reserve do not use one new helper which places a row's payments")
formulas = (:mack_errors, :merz_wuthrich_errors)
need(!isempty(intersect(new, map(reach, formulas)...)) &&
     !any(f -> any(d -> :mack_parameters in called(d), D[f]), formulas),
     "the two error formulas do not take their shared setup from one new function")
need(any(d -> any(contains("ntasks must be at least 1"), strings(d)), D[:in_tasks]),
     "the ntasks message is not in in_tasks, which is to be the one check")

a = load_assumptions("data/assumptions.toml")
tl = load_reserves(a).liability
for k in (0, -1), f in (() -> simulate_losses(a; years = 3, seed = 1, ntasks = k),
                        () -> inflation_factors(a; years = 3, seed = 1, ntasks = k),
                        () -> CapitalModel.yield_changes(a, nothing; years = 3, seed = 1, ntasks = k),
                        () -> CapitalModel.default_losses(a, [1.0], [1.0]; seed = 1, ntasks = k),
                        () -> CapitalModel.operational_losses(a, [1.0]; seed = 1, ntasks = k),
                        () -> simulate_reserve(tl; years = 3, seed = 1, name = "x", ntasks = k),
                        () -> simulate_ultimate(tl; years = 3, seed = 1, name = "x", ntasks = k))
  need(msg(f) == "ntasks must be at least 1, got $k", "ntasks = $k is not refused as before")
end

probe = written("""
using CapitalModel
for name in ("merz_wuthrich_2008", "taylor_ashe_1983"), tail in (1.0, 1.05)
  t = read_triangle(joinpath(ARGS[1], "test", "fixtures", name * ".csv"); tail = tail)
  println("P ", join(CapitalModel.expected_payments(t), " "))
  println("P ", join(vec(simulate_reserve(t; years = 100, seed = 3, name = "p")), " "))
  for e in (mack_errors(t), merz_wuthrich_errors(t))
    println("E ", join([e.by_year; e.total], " "))
  end
end
""")
out(root) = (instantiate(root); r = jl(root, probe, root); need(r.status == 0, tail_(r.err)); split(chomp(r.out), '\n'))
for (x, y) in zip(out(tree("HEAD")), out(tree(BASE)))
  if startswith(y, "P ")
    need(x == y, "payments differ from ", BASE)
  else
    v(s) = parse.(Float64, split(s)[2:end])
    need(length(v(x)) == length(v(y)) && all(isapprox.(v(x), v(y); rtol = 1e-12)), "error formulas differ from ", BASE)
  end
end
