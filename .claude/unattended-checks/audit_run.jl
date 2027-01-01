# go(titles...) runs those testsets of test/testsets.jl alone: (passes, failures and errors).
using Test
cd("test")
isset(x) = x isa Expr && x.head === :macrocall && x.args[1] === Symbol("@testset")
title(x) = first(a for a in x.args if a isa String)
parsed(f, s = read(f, String)) = [x for x in Meta.parseall(s; filename = abspath(f)).args if x isa Expr]
foreach(x -> isset(x) || Core.eval(Main, x), parsed("runtests.jl"))
const BODY = parsed("testsets.jl")
const SETS = filter(isset, BODY)
foreach(x -> isset(x) || (!SCRIPTS && occursin("script_runs = Dict", string(x))) || Core.eval(Main, x), BODY)
function go(names...; from = SETS)
  all(n -> count(x -> occursin(n, title(x)), from) == 1, names) || error("CHECK FAILED: not one testset each: ", names)
  try
    @testset "chosen" begin
      @test false  # so that the counts are thrown
      foreach(x -> any(n -> occursin(n, title(x)), names) && Core.eval(Main, x), from)
    end
  catch e
    e isa Test.TestSetException || rethrow()
    return (e.pass, e.fail + e.error - 1)
  end
end
need(c, why...) = c || error("CHECK FAILED: ", why...)
