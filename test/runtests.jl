using CapitalModel
using Test
using Distributions
using Random

@testset "CapitalModel" begin
  @test isdefined(CapitalModel, :CapitalModel)
end

y = read_years(joinpath(@__DIR__, "..", "data", "twenty_years.csv"))
t = vec(sum(y.net, dims = 2))

@testset "Twenty years" begin
  @test y.classes == ["property", "liability"]
  @test size(y.net) == (20, 2)
  @test sum(y.net, dims = 1) ≈ [919 691]
  @test y.gross[19, 1] == 98
  @test y.gross[20, 1] == 130
  @test y.gross[1:18, :] == y.net[1:18, :]
  @test y.gross[:, 2] == y.net[:, 2]
  @test value_at_risk(t, 0.9) == 106
  @test tail_value_at_risk(t, 0.9) ≈ 129.5
  @test required_capital(t, 90, 0.9) ≈ 39.5
  @test required_capital(t, 90, 0.9; measure = :var) ≈ 16
  @test tail_value_at_risk(y.net[:, 1], 0.9) ≈ 80
  @test tail_value_at_risk(y.net[:, 2], 0.9) ≈ 67.5
  @test allocate_tvar(y.net, 0.9) ≈ [74, 55.5]
  @test sum(allocate_tvar(y.net, 0.9)) ≈ 129.5
  @test allocated_capital(y.net, [50, 40], 0.9) ≈ [24, 15.5]
end

@testset "Gross TVaR" begin
  @test tail_value_at_risk(vec(sum(y.gross, dims = 2)), 0.9) ≈ 149.5
end

@testset "Small cases" begin
  @test tail_value_at_risk([1, 2, 3, 4], 0.625) ≈ (4 + 0.5 * 3) / 1.5
  @test allocate_tvar([10.0 0.0; 0.0 10.0; 1.0 1.0; 0.0 0.0], 0.75) ≈ [5, 5]
  @test allocate_tvar([4 1; 1 2; 2 0; 0 0.5], 0.625) ≈ [(4 + 0.5) / 1.5, (1 + 1) / 1.5]
  @test value_at_risk(collect(1.0:10.0), 0.7) == 7
  @test_throws ArgumentError required_capital([1.0, 2.0], 0, 0.5; measure = :foo)
  for p in (0, 1, 1 - 1e-12)
    @test_throws ArgumentError tail_value_at_risk(t, p)
  end
end

@testset "read_years other classes" begin
  mktempdir() do d
    f = joinpath(d, "x.csv")
    write(f, "year,a_gross,a_net,b_gross,b_net,c_gross,c_net\n1,5,4,3,3,9,8\n2,6,5,2,2,7,7\n")
    r = read_years(f)
    @test r.classes == ["a", "b", "c"]
    @test r.gross == [5.0 3.0 9.0; 6.0 2.0 7.0]
    @test r.net == [4.0 3.0 8.0; 5.0 2.0 7.0]
    bad = joinpath(d, "bad.csv")
    write(bad, "year,a_gross,b_net\n1,5,4\n")
    @test_throws ArgumentError read_years(bad)
  end
end

@testset "LogNormal" begin
  d = LogNormal(0.0, 0.5)
  x = rand(Xoshiro(1), d, 1_000_000)
  @test isapprox(value_at_risk(x, 0.99), quantile(d, 0.99); rtol = 1e-2)
end
