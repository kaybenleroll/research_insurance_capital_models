using CapitalModel
using Test
using Distributions
using Random
using TOML
using SHA: sha256

include("helpers.jl")

# The twenty years of data/twenty_years.csv (the worked example of README.md and
# docs/capital-models.md) and each year's total net loss, used by several testsets.
twenty_years = read_years(joinpath(@__DIR__, "..", "data", "twenty_years.csv"))
twenty_net_totals = vec(sum(twenty_years.net, dims = 2))

@testset "CapitalModel" begin
  # The tests need more than one thread (#82): several check that a result is
  # the same however the work is split into tasks, and only with several threads
  # do those tasks run at the same time, so that a clash between them could show.
  # A one-thread run therefore fails on purpose; the warning names the fix, and
  # the other testsets still run.
  if Threads.nthreads() == 1
    @warn "The tests need more than one thread. Run them with " *
          "`julia --project=. --threads=4 -e 'using Pkg; Pkg.test()'` or `just test`."
  end
  @test Threads.nthreads() > 1
  include("testsets.jl")
end
