using CapitalModel
using Test
using Distributions
using Random
using TOML
using SHA: sha256

include("helpers.jl")

y = read_years(joinpath(@__DIR__, "..", "data", "twenty_years.csv"))
t = vec(sum(y.net, dims = 2))

@testset "CapitalModel" begin
  @test isdefined(CapitalModel, :CapitalModel)
  @test Threads.nthreads() > 1
  include("testsets.jl")
end
