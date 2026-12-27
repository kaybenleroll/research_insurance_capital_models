# Proves: one outer testset holds every testset, asserts several threads, and every 85fba91 assertion remains.
# Names the builder must use: `@test Threads.nthreads() > 1`.
include("ast.jl")
include("old.jl")
include("units.jl")
es = parsed("test/runtests.jl").args
outer = [x for x in es if istest(x)]
length(outer) == 1 || error("#82: ", length(outer), " top-level testsets, not one outer testset")
rest = [x for x in es if x isa Expr && !istest(x)]
any(x -> has(x, istest), rest) && error("#82: a testset sits outside the outer testset")
want = clean(:(Threads.nthreads() > 1))
asserted = Ref(false)
walk(x -> x isa Expr && x.head === :macrocall && x.args[1] === Symbol("@test") && clean(x.args[end]) == want && (asserted[] = true), outer[1])
asserted[] || error("#82: no @test Threads.nthreads() > 1 inside the outer testset")
# every assertion of 85fba91 is still there: b may be read as y5, and a
# @test_throws ArgumentError may have been made to check the message instead
yb(x) = x === :b ? :y5 : x isa Expr ? Expr(x.head, Any[yb(v) for v in x.args]...) : x
function key(x)
  x.args[1] === Symbol("@test_throws") || return yb(clean(x))
  want = x.args[end - 1]
  ok = want === :ArgumentError || want isa String || (want isa Expr && (want.head === :string || (want.head === :call && want.args[1] === :ArgumentError)))
  ok ? (:throws, yb(clean(x.args[end]))) : yb(clean(x))
end
function tally(d)
  out = Dict{Any, Int}()
  for f in files(d)
    walk(x -> x isa Expr && x.head === :macrocall && startswith(string(x.args[1]), "@test") &&
      x.args[1] !== Symbol("@testset") && (k = key(x); out[k] = get(out, k, 0) + 1), parsed(f))
  end
  out
end
now, before = tally("test"), tally(joinpath(OLD, "test"))
gone = [k for (k, n) in before if get(now, k, 0) < n]
isempty(gone) || error("#82: ", length(gone), " assertions of 85fba91 are gone or changed, such as ", join((string(k isa Tuple ? k[2] : k.args[end]) for k in first(gone, 3)), "; "))
