# The testsets of the suite, included in the one outer testset of runtests.jl.
# A file of their own, so that each is compiled by itself and not all of them as
# one block.
#
# The file is kept whole, not split by area (issue #151): its length matters for
# maintainability only, while a split would mean a whole-file diff and care over
# the top-level names the testsets share and the include order of the parts.

@testset "the twenty years give the hand-computed VaR, TVaR, capital and allocation at 90%" begin
  @test twenty_years.classes == ["property", "liability"]
  @test size(twenty_years.net) == (20, 2)
  @test sum(twenty_years.net, dims = 1) ≈ [919 691]
  @test twenty_years.gross[19, 1] == 98
  @test twenty_years.gross[20, 1] == 130
  @test twenty_years.gross[1:18, :] == twenty_years.net[1:18, :]
  @test twenty_years.gross[:, 2] == twenty_years.net[:, 2]
  @test value_at_risk(twenty_net_totals, 0.9) == 106
  @test tail_value_at_risk(twenty_net_totals, 0.9) ≈ 129.5
  @test required_capital(twenty_net_totals, 90, 0.9) ≈ 39.5
  @test required_capital(twenty_net_totals, 90, 0.9; measure = :var) ≈ 16
  @test tail_value_at_risk(twenty_years.net[:, 1], 0.9) ≈ 80
  @test tail_value_at_risk(twenty_years.net[:, 2], 0.9) ≈ 67.5
  @test allocate_tvar(twenty_years.net, 0.9) ≈ [74, 55.5]
  @test sum(allocate_tvar(twenty_years.net, 0.9)) ≈ 129.5
  @test allocated_capital(twenty_years.net, [50, 40], 0.9) ≈ [24, 15.5]
end

@testset "the twenty years' gross TVaR at 90% is 149.5" begin
  @test tail_value_at_risk(vec(sum(twenty_years.gross, dims = 2)), 0.9) ≈ 149.5
end

@testset "tail_value_at_risk, allocate_tvar, value_at_risk of small samples match hand values; p 0, 1 refused" begin
  @test tail_value_at_risk([1, 2, 3, 4], 0.625) ≈ (4 + 0.5 * 3) / 1.5
  @test allocate_tvar([10.0 0.0; 0.0 10.0; 1.0 1.0; 0.0 0.0], 0.75) ≈ [5, 5]
  @test allocate_tvar([4 1; 1 2; 2 0; 0 0.5], 0.625) ≈ [(4 + 0.5) / 1.5, (1 + 1) / 1.5]
  @test value_at_risk(collect(1.0:10.0), 0.7) == 7
  # One value: it is both the VaR and the TVaR, at any p
  for p in (0.5, 0.995)
    @test value_at_risk([5.0], p) == 5.0
    @test tail_value_at_risk([5.0], p) == 5.0
  end
  for (p, msg) in (0 => "p must lie strictly between 0 and 1, got 0",
                   1 => "p must lie strictly between 0 and 1, got 1",
                   1 - 1e-12 => "p = $(1 - 1e-12) leaves no year in the tail of 20")
    @test refusal(() -> tail_value_at_risk(twenty_net_totals, p)) == msg
  end
end

@testset "years -1 is refused by name, 0 gives no rows and 1 one row; simulation_range needs a year; an unknown link.type is named" begin
  a = data_assumptions()
  tl = load_reserves(a).liability
  below = "years must be at least 0, got -1"
  @test refusal(() -> run_model(a; years = -1, seed = 1)) == below
  @test refusal(() -> simulation_range(a; years = -1, seed = 1)) == below
  @test refusal(() -> simulate_reserve(tl; years = -1, seed = 1, name = "x")) == below
  @test refusal(() -> simulate_ultimate(tl; years = -1, seed = 1, name = "x")) == below
  every_column = ["property", "liability", "reserve_property", "reserve_liability",
                  "market_assets", "market_reserves", "default", "operational"]
  # No years: no rows, with every risk's column; no total to take the VaR of
  y0 = run_model(a; years = 0, seed = 1)
  @test y0.classes == every_column && size(y0.gross) == size(y0.net) == (0, 8)
  @test size(simulate_reserve(tl; years = 0, seed = 1, name = "x")) == (0, 10)
  @test length(simulate_ultimate(tl; years = 0, seed = 1, name = "x")) == 0
  @test refusal(() -> simulation_range(a; years = 0, seed = 1)) == "need at least one value"
  # One year: one row; each run's VaR and TVaR are its one total, so the ranges agree
  y1 = run_model(a; years = 1, seed = 1)
  @test y1.classes == every_column && size(y1.gross) == size(y1.net) == (1, 8)
  @test size(simulate_reserve(tl; years = 1, seed = 1, name = "x")) == (1, 10)
  @test length(simulate_ultimate(tl; years = 1, seed = 1, name = "x")) == 1
  r1 = simulation_range(a; years = 1, seed = 1)
  @test r1.var995 == r1.tvar995
  # A link.type that load_assumptions would refuse, set in memory on a copy
  b = with(a, "link.type" => "frank")
  @test refusal(() -> CapitalModel.assumed_link(b)) == "unknown link.type frank"
  @test a["link.type"] == "gaussian"
  # Not tested, by the decision of #119: the catch in src/precompile.jl, which
  # turns a failed precompile workload into a warning. It runs only while the
  # package is precompiled, so a test would have to copy the tree, break a data
  # file and precompile the copy afresh in a new process: the cost of a full
  # precompilation, for one warning.
end

@testset "read_years takes class names from header pairs and refuses unpaired gross and net columns" begin
  mktempdir() do d
    f = joinpath(d, "x.csv")
    write(f, "year,a_gross,a_net,b_gross,b_net,c_gross,c_net\n1,5,4,3,3,9,8\n2,6,5,2,2,7,7\n")
    r = read_years(f)
    @test r.classes == ["a", "b", "c"]
    @test r.gross == [5.0 3.0 9.0; 6.0 2.0 7.0]
    @test r.net == [4.0 3.0 8.0; 5.0 2.0 7.0]
    bad = joinpath(d, "bad.csv")
    write(bad, "year,a_gross,b_net\n1,5,4\n")
    @test refusal(() -> read_years(bad)) == "$bad: columns 2 and 3 must name the same class"
  end
end

@testset "value_at_risk of a million LogNormal draws is within 1% of the 99% quantile" begin
  d = LogNormal(0.0, 0.5)
  x = rand(Xoshiro(1), d, 1_000_000)
  @test isapprox(value_at_risk(x, 0.99), quantile(d, 0.99); rtol = 1e-2)
end

@testset "Layer(retention, limit) recovers the loss above retention up to limit as Float64; negatives refused" begin
  @test fieldnames(Layer) == (:retention, :limit)
  l = Layer(30, 40)
  @test [recovery(l, x) for x in (0, 30, 58, 70, 82)] == [0, 0, 28, 40, 40]
  @test recovery.(l, [58, 82]) == [28, 40]
  @test recovery(l, 58) isa Float64
  @test [recovery(Layer(10, 5), x) for x in (3, 10, 12, 15, 100)] == [0, 0, 2, 5, 5]
  @test recovery(Layer(30.5, 40), 50.25) ≈ 19.75
  @test recovery(Layer(0, Inf), 12) == 12
  @test refusal(() -> Layer(-1, 40)) == "retention must be at least 0, got -1"
  @test refusal(() -> Layer(30, -1)) == "limit must be at least 0, got -1"
end

@testset "gross less net is the layer's recovery on the catastrophes; TVaR, capital, margins match table" begin
  l = Layer(30, 40)
  g = vec(sum(twenty_years.gross, dims = 2))
  n = vec(sum(twenty_years.net, dims = 2))
  # Section 6.3: catastrophe losses of 58 and 82 in years 19 and 20
  @test twenty_years.gross[19, 1] - twenty_years.net[19, 1] == recovery(l, 58)
  @test twenty_years.gross[20, 1] - twenty_years.net[20, 1] == recovery(l, 82)
  @test g[19] - n[19] == recovery(l, 58)
  @test g[20] - n[20] == recovery(l, 82)
  @test twenty_years.gross[1:18, 1] == twenty_years.net[1:18, 1]
  # Section 4.2 table: without the cover, and with it
  @test g[18] == 138 && g[19] == 134 && g[20] == 161
  @test n[18] == 138 && n[19] == 106 && n[20] == 121
  @test tail_value_at_risk(g, 0.9) ≈ 149.5
  @test tail_value_at_risk(n, 0.9) ≈ 129.5
  @test required_capital(g, 95.4, 0.9) ≈ 54.1
  @test required_capital(n, 90, 0.9) ≈ 39.5
  @test 95.4 - sum(g) / 20 ≈ 11.5
  @test 90 - sum(n) / 20 ≈ 9.5
  # The cover costs 5.4 and recovers 3.4 on average
  @test sum(g .- n) / 20 ≈ 3.4
end

@testset "link_scores match set correlation and order, repeat by seed; bad links refused; joint tails as table" begin
  cor2(s) = cor(s[:, 1], s[:, 2])   # of the two columns
  s = link_scores(Independent(), 200_000; seed = 1)
  @test s isa Matrix{Float64} && size(s) == (200_000, 2)
  @test abs(cor2(s)) < 0.01
  @test abs(cor2(link_scores(GaussianLink(0.5), 200_000; seed = 2)) - 0.5) < 0.01
  s = link_scores(Comonotone(), 50; seed = 1)
  @test sortperm(s[:, 1]) == sortperm(s[:, 2])
  s = link_scores(Countermonotone(), 50; seed = 1)
  @test sortperm(s[:, 1]) == reverse(sortperm(s[:, 2]))
  @test link_scores(TLink(0.5, 5), 100; seed = 3) == link_scores(TLink(0.5, 5), 100; seed = 3)
  @test link_scores(Independent(), 100; seed = 3) != link_scores(Independent(), 100; seed = 4)
  @test link_scores(GaussianLink(0), 100; seed = 3) == link_scores(Independent(), 100; seed = 3)
  @test all(isfinite, link_scores(TLink(0.5, 2.5), 1000; seed = 1))
  @test refusal(() -> GaussianLink(1.5)) == "rho must lie between -1 and 1, got 1.5"
  @test refusal(() -> TLink(2, 5)) == "rho must lie between -1 and 1, got 2"
  @test refusal(() -> TLink(0.5, 0)) == "df must be finite and at least 0.1, got 0"
  @test refusal(() -> TLink(0.5, Inf)) == "df must be finite and at least 0.1, got Inf"
  @test refusal(() -> TLink(0.5, 0.05)) == "df must be finite and at least 0.1, got 0.05"
  @test TLink(0.5, 0.1) isa TLink
  # Section 7.2 table: both beyond their own 1 in 100
  n = 1_000_000
  function joint(l)
    s = link_scores(l, n; seed = 7)
    a = sort(s[:, 1])[990_000]
    b = sort(s[:, 2])[990_000]
    count(i -> s[i, 1] > a && s[i, 2] > b, 1:n) / n
  end
  @test abs(joint(Independent()) - 0.0001) < 0.00005
  @test abs(joint(GaussianLink(0.5)) - 0.00129) < 0.0002   # about 1 in 770
  @test abs(joint(TLink(0.5, 5)) - 0.0026) < 0.0003        # about 1 in 385
end

@testset "rand_chisq sample mean and variance are within tolerance of df and 2df for df 5, 2.5 and 0.6" begin
  r = CapitalModel.seeded_rng(11)
  for df in (5.0, 2.5, 0.6)
    x = [CapitalModel.rand_chisq(r, df) for _ in 1:200_000]
    mu = m(x)
    @test abs(mu - df) < 0.03 * df
    @test abs(sum((x .- mu) .^ 2) / length(x) - 2df) < 0.1 * df
  end
end


@testset "link_years orders class two by score rank, keeps net with gross, refuses other than two classes" begin
  a = Years(["a", "b"], [1.0 10; 2 20; 3 30; 4 40], [1.0 9; 2 18; 3 27; 4 36])
  z = link_years(a, Comonotone(); seed = 1)
  @test z.classes == a.classes
  @test z.gross[:, 1] == a.gross[:, 1] && z.net[:, 1] == a.net[:, 1]
  @test z.gross[:, 2] == [10, 20, 30, 40] && z.net[:, 2] == [9, 18, 27, 36]
  z = link_years(a, Countermonotone(); seed = 1)
  @test z.gross[:, 2] == [40, 30, 20, 10] && z.net[:, 2] == [36, 27, 18, 9]
  b = Years(["a", "b"], [3.0 20; 1 40; 4 10; 2 30], [3.0 19; 1 39; 4 9; 2 29])
  z = link_years(b, Comonotone(); seed = 1)
  @test z.gross[:, 2] == [30, 10, 40, 20] && z.net[:, 2] == [29, 9, 39, 19]
  z = link_years(b, Countermonotone(); seed = 1)
  @test z.gross[:, 2] == [20, 40, 10, 30] && z.net[:, 2] == [19, 39, 9, 29]
  # Rows move whole: ranks are on gross, and net goes with its gross
  d = Years(["a", "b"], hcat([1.0, 2, 3], [30.0, 10, 20]), hcat([1.0, 2, 3], [10.0, 30, 20]))
  z = link_years(d, Comonotone(); seed = 1)
  @test z.gross[:, 2] == [10, 20, 30] && z.net[:, 2] == [30, 20, 10]
  @test link_years(Years(["a", "b"], ones(3, 2), ones(3, 2)), Independent(); seed = 1) isa Years
  @test refusal(() -> link_years(Years(["a"], ones(3, 1), ones(3, 1)), Independent(); seed = 1)) == "link_years needs exactly two classes, got 1"
  @test refusal(() -> link_years(Years(["a", "b", "c"], ones(3, 3), ones(3, 3)), Independent(); seed = 1)) == "link_years needs exactly two classes, got 3"
end

@testset "link_years gives table capital for comonotone and countermonotone, repeats by seed, keeps class 1" begin
  K(z) = required_capital(vec(sum(z.net, dims = 2)), 90, 0.9)
  v = copy(twenty_years.net)
  # Section 7.1 table
  z = link_years(twenty_years, Comonotone(); seed = 1)
  @test tail_value_at_risk(vec(sum(z.net, dims = 2)), 0.9) ≈ 147.5
  @test K(z) ≈ 57.5
  @test allocated_capital(z.net, [50, 40], 0.9) ≈ [30, 27.5]
  @test sortperm(z.gross[:, 2]) == sortperm(z.gross[:, 1])
  z = link_years(twenty_years, Countermonotone(); seed = 1)
  @test K(z) ≈ 20.0
  @test maximum(vec(sum(z.net, dims = 2))) == 110
  @test allocated_capital(z.net, [50, 40], 0.9) ≈ [10, 10]
  @test sortperm(z.gross[:, 2]) == reverse(sortperm(z.gross[:, 1]))
  for l in (Independent(), GaussianLink(0.5), TLink(0.5, 5), Comonotone(), Countermonotone())
    z = link_years(twenty_years, l; seed = 2)
    @test z.gross[:, 1] == twenty_years.gross[:, 1] && z.net[:, 1] == twenty_years.net[:, 1]
    @test sort(z.net[:, 2]) == sort(twenty_years.net[:, 2])
    @test sort(z.gross[:, 2]) == sort(twenty_years.gross[:, 2])
  end
  p = link_years(twenty_years, GaussianLink(0.5); seed = 3)
  q = link_years(twenty_years, GaussianLink(0.5); seed = 3)
  @test p.gross == q.gross && p.net == q.net
  @test link_years(twenty_years, Independent(); seed = 1).net != link_years(twenty_years, Independent(); seed = 2).net
  @test twenty_years.net == v   # the input is not changed
  # Swap only the liability losses of years 18 and 20
  s = copy(twenty_years.net)
  s[18, 2], s[20, 2] = s[20, 2], s[18, 2]
  @test required_capital(vec(sum(s, dims = 2)), 90, 0.9) ≈ 48
  # Average over many independent shuffles: TVaR 124.0, capital 34.0
  m = sum(K(link_years(twenty_years, Independent(); seed = i)) for i in 1:20000) / 20000
  @test abs(m - 34.0) < 0.3
end

@testset "data_assumptions has 42 invented entries and set values; loss ratios as planned; negative rho loads" begin
  a = data_assumptions()
  @test a isa Assumptions
  @test length(a.entries) == 42
  @test a["own_funds"] == 60
  @test a["link.type"] == "gaussian"
  @test all(e -> e["invented"] === true, values(a.entries))
  r = loss_ratios(a)
  @test r.plan ≈ [0.85, 0.82]
  @test r.model ≈ [49.35 / 55.4, 34.55 / 40]
  @test r.model ≈ CapitalModel.expected_gross_losses(a) ./ [a["premium.property.gross"], a["premium.liability.gross"]]
  # Broken copies of the file are refused: see "load_assumptions says what is wrong"
  # A negative link is a valid assumption
  @test load_assumptions(changed(set("link.rho", -0.25)))["link.rho"] == -0.25
end

@testset "simulate_losses has right signs, means near targets and split-free draws; bad years, ntasks refused" begin
  a = data_assumptions()
  s = simulate_losses(a; years = 20_000, seed = 1)
  @test s isa Losses
  @test s.classes == ["property", "liability"]
  @test size(s.attritional) == size(s.large) == size(s.catastrophe) == (20_000, 2)
  @test all(==(0), s.catastrophe[:, 2])
  @test all(>(0), s.attritional)
  @test all(>=(0), s.large) && all(>=(0), s.catastrophe)
  g = s.attritional .+ s.large .+ s.catastrophe
  @test abs(m(g[:, 1]) - 49.35) < 1.0
  @test abs(m(g[:, 2]) - 34.55) < 0.6
  @test abs(m(s.attritional[:, 1]) - 38) < 0.1
  @test abs(m(s.catastrophe[:, 1]) - 7.35) < 0.8
  # The same numbers however the work is split, and a short run is the start of a long one
  h(z) = hcat(z.attritional, z.large, z.catastrophe)
  x = h(simulate_losses(a; years = 300, seed = 4, ntasks = 1))
  @test x == h(simulate_losses(a; years = 300, seed = 4, ntasks = 7))
  @test x[1:100, :] == h(simulate_losses(a; years = 100, seed = 4, ntasks = 3))
  @test x != h(simulate_losses(a; years = 300, seed = 5))
  @test size(simulate_losses(a; years = 2, seed = 1, ntasks = 5).large) == (2, 2)
  @test refusal(() -> simulate_losses(a; years = 10, seed = 1, ntasks = 0)) == "ntasks must be at least 1, got 0"
  @test refusal(() -> simulate_losses(a; years = -1, seed = 1)) == "years must be at least 0, got -1"
end

@testset "zero loss parameters give zero losses, or the mean at zero cv" begin
  a = data_assumptions()
  for (c, j) in (("property", 1), ("liability", 2))
    attritional_mean = a["loss.$c.attritional.mean"]
    z = simulate_losses(with(a, "loss.$c.attritional.mean" => 0.0); years = 2000, seed = 7)
    @test all(==(0.0), z.attritional[:, j])
    @test any(>(0), z.large[:, j])
    v = simulate_losses(with(a, "loss.$c.attritional.cv" => 0.0); years = 2000, seed = 7)
    @test all(x -> x ≈ attritional_mean, v.attritional[:, j])
    f = simulate_losses(with(a, "loss.$c.large.frequency" => 0.0); years = 2000, seed = 7)
    @test all(==(0.0), f.large[:, j])
    @test all(>(0), f.attritional[:, j])
  end
end

@testset "link_years follows the scores" begin
  n = 2000
  rng = Xoshiro(1)
  # Squares of normals: continuous, so every gross loss is distinct
  y = Years(["a", "b"], hcat(randn(rng, n), randn(rng, n)) .^ 2,
            hcat(randn(rng, n), randn(rng, n)) .^ 2)
  @test allunique(y.gross[:, 1]) && allunique(y.gross[:, 2])
  for (l, sd) in ((GaussianLink(0.6), 4), (GaussianLink(-0.6), 6), (TLink(0.6, 5), 5))
    s = link_scores(l, n; seed = sd)
    z = link_years(y, l; seed = sd)
    @test sort(collect(zip(rk(z.gross[:, 1]), rk(z.gross[:, 2])))) ==
          sort(collect(zip(rk(s[:, 1]), rk(s[:, 2]))))
  end
end

@testset "run_model: net not above gross, recovery within limit, default link, split-free, net premiums set" begin
  a = data_assumptions()
  x = run_model(a; years = 3000, seed = 3, link = Independent(), without = ["inflation", "reserve", "market", "default", "operational"])
  @test x isa Years
  @test x.classes == ["property", "liability"]
  @test size(x.gross) == size(x.net) == (3000, 2)
  # The cover: property net is never above gross, and recovers at most the limit
  @test all(x.net .<= x.gross)
  @test all(x.gross[:, 1] .- x.net[:, 1] .<= 40 + 1e-9)
  @test any(x.net[:, 1] .< x.gross[:, 1])
  @test x.net[:, 2] == x.gross[:, 2]
  # The property column is the simulation's; the link only moves liability rows
  s = simulate_losses(a; years = 3000, seed = 3)
  @test x.gross[:, 1] == s.attritional[:, 1] .+ s.large[:, 1] .+ s.catastrophe[:, 1]
  @test isapprox(x.gross[:, 1] .- x.net[:, 1], recovery.(Layer(30, 40), s.catastrophe[:, 1]); atol = 1e-9)
  z = run_model(a; years = 3000, seed = 3, link = Comonotone(), without = ["inflation", "reserve", "market", "default", "operational"])
  @test sort(z.net[:, 2]) == sort(x.net[:, 2]) && z.net[:, 1] == x.net[:, 1]
  @test sortperm(z.gross[:, 2]) == sortperm(z.gross[:, 1])
  w = run_model(a; years = 3000, seed = 3, cover = false)
  @test w.net == w.gross
  # The default link is the assumptions' Gaussian link with rho 0.25
  d = run_model(a; years = 3000, seed = 3)
  g = run_model(a; years = 3000, seed = 3, link = GaussianLink(0.25))
  @test d.gross == g.gross && d.net == g.net
  @test run_model(a; years = 3000, seed = 3, ntasks = 1).net == d.net
  @test CapitalModel.net_premiums(a) ≈ [50, 40]
  @test CapitalModel.net_premiums(a; cover = false) ≈ [55.4, 40]
end

@testset "write_years then read_years gives back the same years under the documented header" begin
  a = data_assumptions()
  y = run_model(a; years = 500, seed = 1, without = ["reserve", "market", "default", "operational"])
  p = tempname()
  write_years(p, y)
  r = read_years(p)
  @test r.classes == y.classes && r.gross == y.gross && r.net == y.net
  @test first(eachline(p)) == "year,property_gross,property_net,liability_gross,liability_net"
end

@testset "capital_summary lists its figures in order, and the allocations add up to the capital" begin
  a = data_assumptions()
  y = run_model(a; years = 500, seed = 1, without = ["reserve", "market", "default", "operational"])
  c = CapitalModel.capital_summary(a, y)
  @test first.(c) == ["premium_net", "var995", "tvar995", "required_capital_var995",
                      "required_capital_tvar995", "allocated_tvar995_property",
                      "allocated_tvar995_liability",
                      "allocated_var995_property", "allocated_var995_liability",
                      "plan_loss_ratio_property",
                      "model_loss_ratio_property", "plan_loss_ratio_liability",
                      "model_loss_ratio_liability"]
  v = Dict(c)
  @test v["premium_net"] ≈ 90
  @test v["allocated_tvar995_property"] + v["allocated_tvar995_liability"] ≈ v["required_capital_tvar995"]
  @test v["allocated_var995_property"] + v["allocated_var995_liability"] ≈ v["required_capital_var995"]
  @test v["required_capital_tvar995"] ≈ v["tvar995"] - 90
  @test CapitalModel.capital_summary(a, y; cover = false)[1].second ≈ 95.4
end

@testset "assumed_link gives the link of each link.type, with the assumptions' rho and degrees of freedom" begin
  a = with(data_assumptions(), "link.rho" => -0.6, "link.degrees_of_freedom" => 7.5)   # neither is the file's value
  for (type, l) in ("independent" => Independent(), "gaussian" => GaussianLink(-0.6), "t" => TLink(-0.6, 7.5),
                    "comonotone" => Comonotone(), "countermonotone" => Countermonotone())
    @test CapitalModel.assumed_link(with(a, "link.type" => type)) == l
  end
end

@testset "link_spec and parse_link round-trip every link, and malformed specs are refused" begin
  a = data_assumptions()
  for l in (Independent(), Comonotone(), Countermonotone(), GaussianLink(0.25), TLink(0.3, 6))
    @test CapitalModel.parse_link(CapitalModel.link_spec(l)) == l
  end
  @test CapitalModel.parse_link("t:0.3:6") == TLink(0.3, 6)
  @test CapitalModel.link_spec(CapitalModel.assumed_link(a)) == "gaussian:0.25"
  unknown = "use independent, gaussian:RHO, t:RHO:DF, comonotone or countermonotone"
  for (bad, msg) in ("" => "unknown link : $unknown",
                     "gauss:0.2" => "unknown link gauss:0.2: $unknown",
                     "gaussian" => "unknown link gaussian: $unknown",
                     "gaussian:x" => "link gaussian:x: x is not a number",
                     "t:0.3" => "unknown link t:0.3: $unknown",
                     "gaussian:1.5" => "rho must lie between -1 and 1, got 1.5",
                     "independent:1" => "unknown link independent:1: $unknown")
    @test refusal(() -> CapitalModel.parse_link(bad)) == msg
  end
end

@testset "fixed rounds to the given digits, half away from zero, with no negative zero" begin
  @test CapitalModel.fixed(24, 1) == "24.0"
  @test CapitalModel.fixed(95.4, 3) == "95.400"
  @test CapitalModel.fixed(-0.0004, 3) == "0.000"
  @test CapitalModel.fixed(-1.25, 1) == "-1.3"
  @test CapitalModel.fixed(0.1234, 0) == "0"
end

@testset "fixed gives Inf, -Inf and NaN as Julia prints them, whatever the digits" begin
  @test CapitalModel.fixed(Inf, 3) == "Inf"
  @test CapitalModel.fixed(-Inf, 3) == "-Inf"
  @test CapitalModel.fixed(NaN, 3) == "NaN"
end

@testset "Years is checked when built" begin
  @test refusal(() -> Years(["a"], ones(2, 1), ones(3, 1))) == "gross is (2, 1) but net is (3, 1)"
  @test refusal(() -> Years(["a", "b"], ones(2, 1), ones(2, 1))) == "2 class names for 1 columns"
  @test refusal(() -> Years(["a"], ones(2, 2), ones(2, 2))) == "1 class names for 2 columns"
  y = Years(SubString.(["a", "b"], 1), [1 2; 3 4], [1 1; 2 2])
  @test y.classes == ["a", "b"]
  @test y.gross isa Matrix{Float64}
end

@testset "seed_range known answers" begin
  # prevfloat: within 0.001 strictly, as these checks always were
  @test near(seed_range(100, 1:10), (93.151, 106.849), prevfloat(0.001))
  @test near(seed_range(100, 1:10; level = 0.9), (94.450, 105.550), prevfloat(0.001))
  @test near(seed_range(10, [2.0, 4.0]), (-7.969, 27.969), prevfloat(0.001))
  @test seed_range(7, [3.0, 3.0, 3.0]) == (7.0, 7.0)
  @test seed_range(100, 1:10) isa Tuple{Float64, Float64}
  @test refusal(() -> seed_range(1, [1.0])) == "need at least two values, got 1"
  @test refusal(() -> seed_range(1, Float64[])) == "need at least two values, got 0"
  @test refusal(() -> seed_range(1, [1.0, 2.0]; level = 1)) == "level must lie strictly between 0 and 1, got 1"
end

@testset "simulation_range equals seed_range over runs from consecutive seeds and repeats; one batch refused" begin
  a = data_assumptions()
  r = simulation_range(a; years = 2000, seed = 4, link = Comonotone(), cover = false, batches = 3)
  ts = [vec(sum(run_model(a; years = 2000, seed = s, link = Comonotone(), cover = false).net, dims = 2))
        for s in 4:6]
  v = [value_at_risk(x, 0.995) for x in ts]
  w = [tail_value_at_risk(x, 0.995) for x in ts]
  @test r.var995 == seed_range(v[1], v)
  @test r.tvar995 == seed_range(w[1], w)
  @test r.var995[1] < v[1] < r.var995[2] && r.tvar995[1] < w[1] < r.tvar995[2]
  @test r == simulation_range(a; years = 2000, seed = 4, link = Comonotone(), cover = false, batches = 3)
  @test keys(simulation_range(a; years = 500, seed = 1)) == (:var995, :tvar995)
  @test_throws ArgumentError("batches must be at least 2, got 1") simulation_range(a; years = 500, seed = 1, batches = 1)
end

@testset "allocate_var known answers" begin
  @test var_band(100_000, 0.995) == 99457:99544
  @test var_band(10_000, 0.995) == 9937:9964
  @test var_band(20, 0.9) == 16:20
  @test var_band(5, 0.995) == 5:5
  @test refusal(() -> var_band(10, 1)) == "p must lie strictly between 0 and 1, got 1"
  @test refusal(() -> var_band(0, 0.5)) == "need at least one value"
  @test allocate_var(twenty_years.net, 0.9; ranks = 17:19) ≈ [106 * 207 / 329, 106 * 122 / 329]
  @test allocate_var(twenty_years.net, 0.9) ≈ [106 * 316 / 558, 106 * 242 / 558]
  @test sum(allocate_var(twenty_years.net, 0.9)) ≈ 106
  m = [1.0 0; 4 0; 0 4; 10 0]
  for x in (m, m[[1, 3, 2, 4], :]), r in (2:2, 3:3)
    @test allocate_var(x, 0.5; ranks = r) ≈ [2, 2]
  end
  @test refusal(() -> allocate_var(twenty_years.net, 0.9; ranks = 0:3)) == "ranks must be a non-empty range within 1:20, got 0:3"
  @test refusal(() -> allocate_var(twenty_years.net, 0.9; ranks = 19:21)) == "ranks must be a non-empty range within 1:20, got 19:21"
  @test refusal(() -> allocate_var(twenty_years.net, 0.9; ranks = 5:4)) == "ranks must be a non-empty range within 1:20, got 5:4"
  @test refusal(() -> allocate_var(zeros(4, 2), 0.5)) == "the band's average total is zero, so it cannot be scaled to the VaR"
  k = allocated_var_capital(twenty_years.net, [50.0, 40.0], 0.9)
  @test k ≈ [106 * 316 / 558 - 50, 106 * 242 / 558 - 40]
  @test sum(k) ≈ required_capital(twenty_net_totals, 90, 0.9; measure = :var)
  @test refusal(() -> allocated_var_capital(twenty_years.net, [50.0], 0.9)) == "need one premium per class"
end

# Link first, then inflate: in runs of `n` years from `seed`, for each (link,
# without) of `cases`, row i of both classes takes year i's surprise, carried on
# over the class's payment pattern (economy.inflation.carry_over).
function inflated_as_patterned(a, n, seed, cases)
  s = simulate_losses(a; years = n, seed = seed)
  f = inflation_factors(a; years = n, seed = seed)
  r = load_reserves(a)
  c = a["economy.inflation.carry_over"]
  gp = [carried_factor(pattern(r.property), x - 1, c) for x in f]
  gl = [carried_factor(pattern(r.liability), x - 1, c) for x in f]
  for (l, w) in cases
    on = run_model(a; years = n, seed = seed, link = l, without = w)
    off = run_model(a; years = n, seed = seed, link = l, without = [w; "inflation"])
    @test isapprox(on.gross[:, 2], off.gross[:, 2] .* gl; rtol = 1e-12)
    @test on.net[:, 2] == on.gross[:, 2]
    @test isapprox(on.gross[:, 1] .- off.gross[:, 1], (s.attritional[:, 1] .+ s.large[:, 1]) .* (gp .- 1); atol = 1e-9)
    # Catastrophe losses are not inflated, so the recoveries do not change
    @test isapprox(on.gross .- on.net, off.gross .- off.net; atol = 1e-9)
  end
end

@testset "inflation_factors: mean near 1, sd near 0.04, split-free; inflate after link; bad input refused" begin
  a = data_assumptions()
  @test a["economy.inflation.cv"] == 0.04
  f = inflation_factors(a; years = 20_000, seed = 1)
  @test f isa Vector{Float64} && length(f) == 20_000 && all(>(0), f)
  @test abs(m(f) - 1) < 0.002 && abs(sd(f) - 0.04) < 0.002
  # A short run is the start of a long one, and the split of the work does not matter
  @test inflation_factors(a; years = 100, seed = 1) == f[1:100]
  @test inflation_factors(a; years = 300, seed = 4, ntasks = 1) ==
        inflation_factors(a; years = 300, seed = 4, ntasks = 7)
  @test inflation_factors(a; years = 300, seed = 4) != inflation_factors(a; years = 300, seed = 5)
  @test isempty(inflation_factors(a; years = 0, seed = 1))
  @test refusal(() -> inflation_factors(a; years = -1, seed = 1)) == "years must be at least 0, got -1"
  @test refusal(() -> inflation_factors(a; years = 10, seed = 1, ntasks = 0)) == "ntasks must be at least 1, got 0"
  # Link first, then inflate, at every link
  n = 2000
  s = simulate_losses(a; years = n, seed = 2)
  inflated_as_patterned(a, n, 2, [(l, String[]) for l in (Independent(), GaussianLink(0.25), TLink(0.25, 5),
                                                           Comonotone(), Countermonotone())])
  # Inflation is on unless switched off, and off gives the uninflated simulation
  d = run_model(a; years = n, seed = 2)
  @test d.gross == run_model(a; years = n, seed = 2, without = String[]).gross
  @test d.gross != run_model(a; years = n, seed = 2, without = ["inflation"]).gross
  @test run_model(a; years = n, seed = 2, without = ["inflation"]).gross[:, 1] ==
        s.attritional[:, 1] .+ s.large[:, 1] .+ s.catastrophe[:, 1]
  @test same_in_one_task_or_seven(a)
  # With no spread every factor is 1 and nothing moves
  b = with(a, "economy.inflation.cv" => 0.0)
  @test all(==(1), inflation_factors(b; years = 100, seed = 1))
  z = run_model(b; years = 500, seed = 2)
  o = run_model(b; years = 500, seed = 2, without = ["inflation"])
  @test z.gross == o.gross && z.net == o.net
  # Unknown names are refused
  @test_throws ArgumentError("unknown risk \"nope\" in without: use inflation, reserve, market, default, operational") run_model(a; years = 10, seed = 1, without = ["nope"])
  @test_throws ArgumentError("unknown risk \"nope\" in without: use inflation, reserve, market, default, operational") simulation_range(a; years = 10, seed = 1, without = ["nope"])
  r = simulation_range(a; years = 1000, seed = 4, batches = 3, without = ["inflation"])
  ts = [vec(sum(run_model(a; years = 1000, seed = k, without = ["inflation"]).net, dims = 2)) for k in 4:6]
  v = [value_at_risk(x, 0.995) for x in ts]
  @test r.var995 == seed_range(v[1], v)
  @test r != simulation_range(a; years = 1000, seed = 4, batches = 3)
end

@testset "carry-over inflates new business over each payment pattern; with none the year's own factor applies" begin
  a = data_assumptions()
  @test a["economy.inflation.carry_over"] == 0.5
  r = load_reserves(a)
  # Each class's payment pattern, from its restated triangle
  wp, wl = pattern(r.property), pattern(r.liability)
  @test length(wp) == 6 && length(wl) == 11
  @test round.(wp; digits = 4) == [0.5061, 0.3498, 0.0803, 0.0550, 0.0063, 0.0024]
  c = a["economy.inflation.carry_over"]
  # A 4% surprise adds about 5.2% to property and 6.7% to liability, not 4%
  @test round(carried_factor(wp, 0.04, c); digits = 5) == 1.05217
  @test round(carried_factor(wl, 0.04, c); digits = 5) == 1.06671
  n = 2000
  s = simulate_losses(a; years = n, seed = 5)
  f = inflation_factors(a; years = n, seed = 5)
  # The pattern comes from the triangles whatever `without` says, reserve included
  inflated_as_patterned(a, n, 5, [(Independent(), String[]), (GaussianLink(0.25), String[]),
                                  (Comonotone(), String[]), (GaussianLink(0.25), ["reserve"])])
  # With no carry-over the factor is the year's own, 1 + s
  a0 = with(a, "economy.inflation.carry_over" => 0.0)
  on = run_model(a0; years = n, seed = 5)
  off = run_model(a0; years = n, seed = 5, without = ["inflation"])
  @test isapprox(on.gross[:, 2], off.gross[:, 2] .* f; rtol = 1e-12)
  @test isapprox(on.gross[:, 1] .- off.gross[:, 1], (s.attritional[:, 1] .+ s.large[:, 1]) .* (f .- 1); atol = 1e-9)
end

@testset "payment_pattern gives each class's shares of the ultimate by development year, as worked by hand" begin
  r = load_reserves(data_assumptions())
  wp, wl = CapitalModel.payment_pattern(r.property), CapitalModel.payment_pattern(r.liability)
  # Against the helper's working from the chain-ladder factors and the tail
  @test wp ≈ pattern(r.property) rtol = 1e-12
  @test wl ≈ pattern(r.liability) rtol = 1e-12
  # Property: six development years, no tail; liability: ten and its tail
  @test round.(wp; digits = 4) == [0.5061, 0.3498, 0.0803, 0.0550, 0.0063, 0.0024]
  @test round.(wl; digits = 4) == [0.1811, 0.2166, 0.1841, 0.1572, 0.0869, 0.0600, 0.0475, 0.0254, 0.0177, 0.0136, 0.0099]
  @test wl[end] ≈ 0.01 / 1.01 rtol = 1e-12
  @test sum(wp) ≈ 1 && sum(wl) ≈ 1
end

tri(r) = [j <= length(r[i]) ? Float64(r[i][j]) : NaN for i in eachindex(r), j in eachindex(r)]
# The published triangles live in test/fixtures; a missing file fails the tests.
fixture(f) = read_triangle(joinpath(@__DIR__, "fixtures", f * ".csv"))

@testset "chain_ladder and error formulas match published and hand triangles; tail; bad triangles refused" begin
  # Merz and Wuthrich (2008), Tables 2 to 4
  t = fixture("merz_wuthrich_2008")
  @test size(t.paid) == (9, 9) && t.tail == 1.0
  @test t.paid[1, :] == [2202584, 3210449, 3468122, 3545070, 3621627, 3644636, 3669012, 3674511, 3678633]
  @test t.paid[9, 1] == 2144738 && isnan(t.paid[9, 2])
  r = chain_ladder(t).reserves
  e = merz_wuthrich_errors(t)
  u = mack_errors(t)
  @test r[1] == 0
  @test near(r[2:end], [4378, 9348, 28392, 51444, 111811, 187084, 411864, 1433505], 2.5)
  @test near(e.by_year[2:end], [567, 1488, 3923, 9723, 28443, 20954, 28119, 53320], 2.5)
  @test near(u.by_year[2:end], [567, 1566, 4157, 10536, 30319, 35967, 45090, 69552], 2.5)
  @test near([sum(r), e.total, u.total], [2237826, 81080, 108401], 1)
  # The paper's actual next diagonal
  g = one_year_result(t, [3678633, 3906738, 3902130, 3564470, 3624784, 3679909, 3511860, 3376375, 3218196])
  @test near(-g.loss, [0, 65, 1698, 4347, -15050, 18360, -2767, 10731, -57458], 1.5)
  @test abs(sum(g.loss) - 40075) <= 1
  # Taylor and Ashe (1983), as printed by England, Verrall and Wuthrich (2019)
  t = fixture("taylor_ashe_1983")
  r = chain_ladder(t).reserves
  e = merz_wuthrich_errors(t)
  u = mack_errors(t)
  @test near(r[2:end], [94634, 469511, 709638, 984889, 1419459, 2177641, 3920301, 4278972, 4625811], 1)
  @test near(e.by_year[2:end], [75535, 105309, 79846, 235115, 318427, 361089, 629681, 588662, 1029925], 1)
  @test near(u.by_year[2:end], [75535, 121699, 133549, 261406, 411010, 558317, 875328, 971258, 1363155], 1)
  @test near([sum(r), e.total, u.total], [18680856, 1778968, 2447095], 1)
  # Section 6.4's three-year triangle
  s = Triangle(tri([[50, 75, 90], [60, 90], [56]]))
  @test chain_ladder(s).factors ≈ [1.5, 1.2]
  @test near(chain_ladder(s).reserves, [0, 18, 44.8], 1e-9)
  @test near(one_year_result(s, [90, 108, 96]).loss, [0, 0, 14.4], 1e-9)
  @test near(one_year_result(s, [90, 108, 84]).loss, [0, 0, 0], 1e-9)
  @test refusal(() -> mack_errors(s)) == "the error formulas need at least four origin years, got 3"
  @test refusal(() -> merz_wuthrich_errors(s)) == "the error formulas need at least four origin years, got 3"
  @test refusal(() -> one_year_result(s, [90, 108])) == "need one next amount per origin year (3), got 2"
  # A tail: the oldest year's reserve, and its error, which is all process
  w = Triangle(t.paid; tail = 1.01)
  @test chain_ladder(w).reserves[1] ≈ 0.01 * t.paid[1, 10]
  @test chain_ladder(w).reserves[2:end] ≈ 1.01 .* r[2:end] .+ 0.01 .* [t.paid[i, 11 - i] for i in 2:10]
  @test merz_wuthrich_errors(w).by_year[1] ≈ mack_errors(w).by_year[1] > 0
  @test mack_errors(w).total > u.total && merz_wuthrich_errors(w).total > e.total
  # Badly formed triangles are refused
  @test refusal(() -> Triangle(ones(3, 2))) == "a triangle must be square, got 3 by 2"
  @test refusal(() -> Triangle(ones(3, 3))) == "cell (2, 3) is in the future and must be NaN"
  @test refusal(() -> Triangle(tri([[50, 75, 90], [60, 90], [56]]); tail = 0.99)) ==
        "tail must be a finite number of at least 1, got 0.99"
  @test refusal(() -> Triangle(tri([[50, 75, 90], [60, NaN], [56]]))) == "cell (2, 2) must be a positive number, got NaN"
  @test refusal(() -> Triangle(tri([[50, 75, 90], [60, 90], [-56]]))) == "cell (3, 1) must be a positive number, got -56.0"
  @test refusal(() -> Triangle(tri([[50, 75, 90], [0, 90], [56]]))) == "cell (2, 1) must be a positive number, got 0.0"
  @test refusal(() -> Triangle(tri([[50, 75, Inf], [60, 90], [56]]))) == "cell (1, 3) must be a positive number, got Inf"
  mktempdir() do d
    p = joinpath(d, "t.csv")
    write(p, "# a source\norigin_year,paid_1,paid_2,paid_3\n1,50,75,90\n2,60,90,\n# a note\n3,56,,\n")
    @test isequal(read_triangle(p).paid, s.paid)
    @test read_triangle(p; tail = 1.05).tail == 1.05
    write(p, "origin_year,paid_1,paid_2,paid_3\n1,50,75,90\n2,60,90\n3,56,,\n")
    @test refusal(() -> read_triangle(p)) == "$p: line 3 has 3 fields, expected 4"
  end
end

@testset "load_reserves gives both triangles; reserves and errors near set figures; restate needs all rates" begin
  a = data_assumptions()
  @test a["reserve.liability.tail_factor"] == 1.01
  r = load_reserves(a)
  @test keys(r) == (:property, :liability)
  @test r.property isa Triangle && r.liability isa Triangle
  @test r.property.tail == 1.0 && r.liability.tail == 1.01
  @test size(r.property.paid) == (6, 6) && size(r.liability.paid) == (10, 10)
  # Restated reserves, one-year (Merz-Wuthrich) and ultimate (Mack) standard
  # errors of the two triangles: the figures README.md gives under "Reserve
  # risk". They change only with a deliberate change to the model or to the
  # data files; update README.md with them.
  for (t, res, one, ult) in ((r.property, 30.000, 3.000, 3.395), (r.liability, 69.995, 9.512, 14.578))
    @test near([sum(chain_ladder(t).reserves), merz_wuthrich_errors(t).total, mack_errors(t).total],
               [res, one, ult], 0.002)
  end
  # Restated: the oldest first payment carries five later years and half its own
  rate = Dict(1 => 0.020, 2 => 0.025, 3 => 0.020, 4 => 0.030, 5 => 0.025,
              6 => 0.030, 7 => 0.060, 8 => 0.080, 9 => 0.050, 10 => 0.035)
  later(c) = prod(1 + rate[d] for d in (c + 1):10; init = 1.0)
  @test r.property.paid[1, 1] ≈ 13.79 * sqrt(1.025) * later(5)
  @test r.liability.paid[1, 1] ≈ 2.63 * sqrt(1.02) * later(1)
  @test r.liability.paid[10, 1] ≈ 5.72 * sqrt(1.035)
  @test r.property.paid[1, 2] ≈ r.property.paid[1, 1] + (24.76 - 13.79) * sqrt(1.03) * later(6)
  @test near([r.property.paid[1, 1], r.liability.paid[1, 1], r.liability.paid[10, 1]], [17.8902, 3.7570, 5.8192], 0.001)
  # As paid, the liability one-year error is 13.2% of the reserve; restated, 13.6%
  p = read_triangle(joinpath(@__DIR__, "..", "data", "triangle_liability.csv"); tail = 1.01)
  @test round(merz_wuthrich_errors(p).total / sum(chain_ladder(p).reserves); digits = 3) == 0.132
  @test round(merz_wuthrich_errors(r.liability).total / sum(chain_ladder(r.liability).reserves); digits = 3) == 0.136
  # The reserves add up to the expected payments by future year
  @test round.(CapitalModel.expected_payments(r.property); digits = 2) == [20.81, 6.01, 2.71, 0.37, 0.10]
  @test sum(CapitalModel.expected_payments(r.liability)) ≈ sum(chain_ladder(r.liability).reserves)
  # Every calendar year the triangle needs must have a rate
  @test_throws ArgumentError("need a rate for every calendar year from 5 to 10") CapitalModel.restate(r.property, Dict(y => 0.02 for y in 6:10))
  @test CapitalModel.restate(read_triangle(joinpath(@__DIR__, "..", "data", "triangle_property.csv")),
                             Dict(y => 0.0 for y in 5:10)).paid[1, 1] ≈ 13.79
end

@testset "reserve bootstrap against the formulas" begin
  a = data_assumptions()
  r = load_reserves(a)
  n = 400_000
  for (name, t) in (("mw", fixture("merz_wuthrich_2008")), ("b", fixture("taylor_ashe_1983")),
                    ("property", r.property), ("liability", r.liability))
    res = sum(chain_ladder(t).reserves)
    y = simulate_reserve(t; years = n, seed = 3, name = name)
    @test size(y) == (n, size(t.paid, 1) - 1 + (t.tail > 1))
    x = vec(sum(y; dims = 2)) .- res
    u = simulate_ultimate(t; years = n, seed = 3, name = name) .- res
    @test abs(sd(x) / merz_wuthrich_errors(t).total - 1) < 0.01
    @test abs(sd(u) / mack_errors(t).total - 1) < 0.01
    @test abs(m(x)) < 0.001 * res
    @test abs(m(u)) < 0.001 * res
    # On average next year's payments are the expected ones
    @test abs(m(y[:, 1]) / CapitalModel.expected_payments(t)[1] - 1) < 0.01
    # England, Verrall and Wuthrich (2019): Taylor-Ashe's one-year 99.5% VaR
    name == "b" && @test abs(value_at_risk(x, 0.995) / 4_867_412 - 1) < 0.02
  end
  t = r.liability
  y = simulate_reserve(t; years = 300, seed = 4, name = "liability", ntasks = 1)
  @test y == simulate_reserve(t; years = 300, seed = 4, name = "liability", ntasks = 7)
  @test y[1:100, :] == simulate_reserve(t; years = 100, seed = 4, name = "liability")
  @test y != simulate_reserve(t; years = 300, seed = 5, name = "liability")
  @test y != simulate_reserve(t; years = 300, seed = 4, name = "property")
  u = simulate_ultimate(t; years = 300, seed = 4, name = "liability", ntasks = 1)
  @test u == simulate_ultimate(t; years = 300, seed = 4, name = "liability", ntasks = 7)
  @test u[1:100] == simulate_ultimate(t; years = 100, seed = 4, name = "liability")
  @test_throws ArgumentError("years must be at least 0, got -1") simulate_reserve(t; years = -1, seed = 1, name = "x")
  @test_throws ArgumentError("ntasks must be at least 1, got 0") simulate_ultimate(t; years = 10, seed = 1, name = "x", ntasks = 0)
  s = Triangle(tri([[50, 75, 90], [60, 90], [56]]))
  @test_throws ArgumentError("the error formulas need at least four origin years, got 3") simulate_reserve(s; years = 10, seed = 1, name = "x")
end

@testset "capital_summary splits capital over any columns, finds premiums by name, refuses duplicate columns" begin
  a = data_assumptions()
  # 200 years whose total net loss is the year's number, split 0.5, 0.2, 0.3:
  # the VaR is 199 (spread over ranks 198 to 200) and the TVaR 200
  names = ["property", "x", "liability"]
  w = (1:200) .* [0.5 0.2 0.3]
  c = CapitalModel.capital_summary(a, Years(names, w, w))
  v = Dict(c)
  @test v["premium_net"] ≈ 90
  @test v["required_capital_var995"] ≈ 109 && v["required_capital_tvar995"] ≈ 110
  @test [v["allocated_tvar995_" * k] for k in names] ≈ [50, 40, 20]
  @test [v["allocated_var995_" * k] for k in names] ≈ [49.5, 39.8, 19.7]
  # One split per column, in the columns' order, and the shares add up
  @test filter(k -> startswith(k, "allocated_"), first.(c)) ==
        vcat("allocated_tvar995_" .* names, "allocated_var995_" .* names)
  for m in ("tvar995", "var995")
    @test sum(v["allocated_$(m)_" * k] for k in names) ≈ v["required_capital_" * m]
  end
  # Premiums go by name, not position: another order gives the same figures
  o = [3, 1, 2]
  u = Dict(CapitalModel.capital_summary(a, Years(names[o], w[:, o], w[:, o])))
  @test keys(u) == keys(v) && all(k -> u[k] ≈ v[k], keys(v))
  @test CapitalModel.column_premiums(a, ["x", "liability", "property"]) ≈ [0, 40, 50]
  @test CapitalModel.column_premiums(a, ["property", "x", "liability"]; cover = false) ≈ [55.4, 0, 40]
  @test Dict(CapitalModel.capital_summary(a, Years(names, w, w); cover = false))["premium_net"] ≈ 95.4
  # Four columns, none of them premium-bearing beyond the two classes
  q = hcat(w, (1:200) .* 0.1)
  k = Dict(CapitalModel.capital_summary(a, Years(vcat(names, "y"), q, q)))
  @test sum(k["allocated_tvar995_" * c] for c in vcat(names, "y")) ≈ k["required_capital_tvar995"]
  @test k["allocated_tvar995_y"] ≈ 20 && k["allocated_var995_y"] ≈ 19.9
  @test refusal(() -> CapitalModel.capital_summary(a, Years(["property", "property"], w[:, 1:2], w[:, 1:2]))) == "column names must differ, got property, property"
end

@testset "reserve risk in the model" begin
  a = data_assumptions()
  @test [a["link.reserve_property.rho"], a["link.reserve_liability.rho"], a["economy.expected_inflation"],
         a["economy.yield"], a["economy.inflation.carry_over"]] == [0.5, 0.5, 0.03, 0.03, 0.5]
  r = load_reserves(a)
  P = CapitalModel.expected_payments(r.property)
  L = CapitalModel.expected_payments(r.liability)
  R = [sum(chain_ladder(r.property).reserves), sum(chain_ladder(r.liability).reserves)]
  z = with(a, "economy.inflation.carry_over" => 0.0)
  n = 4000
  on = run_model(a; years = n, seed = 2)
  W = ["inflation"]
  @testset "value_payments values the payments at the yield and carries a surprise over them" begin
    # The yield equals expected inflation, so the value is the sum of the payments
    @test value_payments(a, P) ≈ sum(P) && value_payments(a, L) ≈ sum(L)
    @test value_payments(a, Float64[]) == 0
    # Year t's payment is multiplied by (1 + s)(1 + s/2)(1 + s/4)... to t terms
    @test value_payments(a, [1.0, 1.0]; surprise = 0.04) ≈ 1.04 + 1.04 * 1.02
    @test value_payments(a, [0.0, 0.0, 1.0]; surprise = -0.04) ≈ 0.96 * 0.98 * 0.99
    @test value_payments(z, [1.0, 2.0, 3.0]; surprise = 0.04) ≈ 6 * 1.04
    add(b, p) = value_payments(b, p; surprise = 0.04) - value_payments(b, p)
    @test round.([add(z, P), add(z, L), add(a, P), add(a, L)]; digits = 2) == [1.20, 2.80, 1.43, 4.27]
    # Discounted from mid-year: a yield above expected inflation lowers the value
    y5 = with(a, "economy.yield" => 0.05)
    @test value_payments(y5, [1.0, 1.0]) ≈ (1.03 / 1.05)^0.5 + (1.03 / 1.05)^1.5
    @test value_payments(y5, L) < sum(L) - 1
    @test refusal(() -> value_payments(a, P; surprise = -1)) == "surprise must be above -1, got -1"
  end
  @testset "two reserve columns follow the classes, gross equal to net" begin
    # Two more columns, after the classes; no cover on old claims
    @test on.classes[1:4] == ["property", "liability", "reserve_property", "reserve_liability"]
    @test on.gross[:, 3:4] == on.net[:, 3:4]
  end
  @testset "switched off, reserve risk has no column and the others are unchanged" begin
    # Switched off, the other columns are exactly as before; and a risk switched off has no column
    off = run_model(a; years = n, seed = 2, without = ["reserve"])
    @test !any(startswith("reserve"), off.classes) && !("market_reserves" in off.classes)
    @test off.classes == filter(c -> !startswith(c, "reserve") && c != "market_reserves", on.classes)
    @test same_columns(off, on)
  end
  @testset "the run is the same in one task or seven" begin
    @test same_in_one_task_or_seven(a)
  end
  @testset "without inflation each reserve column is the bootstrap's one-year loss, linked by rank" begin
    # Without inflation, each column is the bootstrap's one-year loss, linked
    base = run_model(a; years = n, seed = 2, without = W)
    y0 = run_model(with(a, "link.reserve_property.rho" => 0.0, "link.reserve_liability.rho" => 0.0);
                   years = n, seed = 2, without = W, link = Comonotone())
    y1 = run_model(with(a, "link.reserve_property.rho" => 1.0, "link.reserve_liability.rho" => 1.0);
                   years = n, seed = 2, without = W)
    for (j, name, t) in ((3, "property", r.property), (4, "liability", r.liability))
      x = base.net[:, j]
      sim = vec(sum(simulate_reserve(t; years = n, seed = 2, name = name); dims = 2)) .- R[j - 2]
      @test isapprox(sort(x), sort(sim); atol = 1e-9)
      s = merz_wuthrich_errors(t).total
      @test abs(sd(x) / s - 1) < 0.06 && abs(m(x)) < 0.1 * s
      # The link moves whole rows: the same values at any link
      @test sort(y0.net[:, j]) == sort(x) && sort(y1.net[:, j]) == sort(x)
      # A rank link of 0.5 with the class's own gross loss, of 1 the same ranks, of 0 none.
      # 0.483 is the rank correlation of a Gaussian link with rho 0.5: (6 / pi) * asin(0.25)
      @test abs(cor(rk(x), rk(base.gross[:, j - 2])) - 0.483) < 0.06
      @test rk(y1.net[:, j]) == rk(y1.gross[:, j - 2])
      @test all(k -> abs(cor(rk(y0.net[:, j]), rk(y0.gross[:, k]))) < 0.06, 1:2)
    end
    @test abs(cor(rk(y0.net[:, 3]), rk(y0.net[:, 4]))) < 0.06
  end
  @testset "linked, then inflated: the surprise scales the value and the carry-over follows its sign" begin
    # Link, then inflate, then value: with no carry-over the surprise scales the whole value
    f = inflation_factors(a; years = n, seed = 2)
    z0 = run_model(z; years = n, seed = 2)
    z1 = run_model(z; years = n, seed = 2, without = W)
    for j in 3:4
      @test isapprox(z0.net[:, j] .+ R[j - 2], f .* (z1.net[:, j] .+ R[j - 2]); atol = 1e-9)
      # The carry-over adds to a positive surprise and takes from a negative one; strictly,
      # so that a carry-over with no effect (a difference of 0) fails
      @test m((on.net[:, j] .- z0.net[:, j]) .* (f .- 1) .> 0) > 0.98
    end
  end
  @testset "the reserve columns take no premium and every column's share adds up" begin
    # The reserve columns take no premium, and every column's share adds up
    v = Dict(CapitalModel.capital_summary(a, on))
    @test v["premium_net"] ≈ 90
    for k in ("tvar995", "var995")
      @test sum(v["allocated_$(k)_" * c] for c in on.classes) ≈ v["required_capital_" * k]
    end
  end
  @testset "without takes reserve and refuses an unknown risk" begin
    # The names that without takes
    @test CapitalModel.check_without(["inflation", "reserve"]) === nothing
    @test_throws ArgumentError("unknown risk \"reserves\" in without: use inflation, reserve, market, default, operational") run_model(a; years = 10, seed = 1, without = ["reserves"])
  end
end

@testset "market risk" begin
  a = data_assumptions()
  @test [a["market.assets"], a["market.duration"], a["market.yield_per_inflation"],
         a["market.yield_sd"]] == [160, 3, 0.5, 0.5]
  r = load_reserves(a)
  P = CapitalModel.expected_payments(r.property)
  L = CapitalModel.expected_payments(r.liability)
  n = 4000
  f = inflation_factors(a; years = n, seed = 2)
  q = with(a, "market.yield_sd" => 0.0)
  on = run_model(a; years = n, seed = 2)
  j = column(on, "market_assets")
  @testset "assets less the opening reserves are the own funds" begin
    # Assets less the two opening reserves are own funds
    @test abs(a["market.assets"] - sum(P) - sum(L) - a["own_funds"]) < 0.01
  end
  @testset "a change of yield revalues later payments only" begin
    # Yields up: next year's payment is unaffected, later ones are discounted
    # at the old yield for a year and at the new one for t - 1.5 years
    @test value_payments(a, [1.0]; yield_change = 2.0) ≈ 1
    @test value_payments(a, [0.0, 1.0]; yield_change = 2.0) ≈ (1.03 / 1.05)^0.5
    @test value_payments(a, [0.0, 0.0, 1.0]; yield_change = -1.0) ≈ (1.03 / 1.02)^1.5
    @test value_payments(a, L; yield_change = 0.0) == value_payments(a, L)
    @test value_payments(a, L; surprise = 0.04, yield_change = 0) == value_payments(a, L; surprise = 0.04)
    @test refusal(() -> value_payments(a, L; yield_change = -103.0)) == "the yield after a change of -103.0 points must be above -100%, got -100.0%"
  end
  @testset "surprise inflation of 4% costs the bonds 9.6 and gives the reserves 0.17 and 2.04" begin
    # Section 6.5: 4% surprise inflation lifts yields 2 points; the bonds lose 9.6
    # and, on the expected payments, the reserves gain 0.17 and 2.04
    dy = 0.5 * 4
    @test CapitalModel.bond_loss(a, dy) ≈ 9.6
    gain(p, s, d) = value_payments(a, p; surprise = s) - value_payments(a, p; surprise = s, yield_change = d)
    @test round.([gain(P, 0.04, dy), gain(L, 0.04, dy)]; digits = 2) == [0.17, 2.04]
    # Yields up 1 point and no inflation: the reserves gain 1.05 in all
    @test round(gain(P, 0.0, 1.0) + gain(L, 0.0, 1.0); digits = 2) == 1.05
  end
  @testset "each year's yield change is half a point per 1% of surprise plus its own noise" begin
    # Each year's yield change: half a point per 1% of surprise, plus its own noise
    @test CapitalModel.yield_changes(q, f; years = n, seed = 2) ≈ 50 .* (f .- 1)
    @test all(==(0), CapitalModel.yield_changes(q, nothing; years = n, seed = 2))
    u = CapitalModel.yield_changes(a, nothing; years = n, seed = 2)
    @test abs(sd(u) / 0.5 - 1) < 0.05 && abs(m(u)) < 0.03
    @test CapitalModel.yield_changes(a, f; years = n, seed = 2) ≈ 50 .* (f .- 1) .+ u
    @test CapitalModel.yield_changes(a, f[1:300]; years = 300, seed = 2, ntasks = 1) ==
          CapitalModel.yield_changes(a, f[1:300]; years = 300, seed = 2, ntasks = 7)
    @test refusal(() -> CapitalModel.yield_changes(a, f; years = 10, seed = 2)) == "need one inflation factor per year (10), got 4000"
  end
  @testset "two market columns follow the reserves, the assets column the bond loss" begin
    # Two more columns after the reserves; gross equals net
    @test on.classes[j:(j + 1)] == ["market_assets", "market_reserves"]
    @test on.gross[:, j:(j + 1)] == on.net[:, j:(j + 1)]
    @test on.net[:, j] ≈ [CapitalModel.bond_loss(a, d) for d in CapitalModel.yield_changes(a, f; years = n, seed = 2)]
  end
  @testset "the bonds lose when the reserves gain" begin
    # The bonds lose when the reserves gain
    @test cor(on.net[:, j], on.net[:, j + 1]) < -0.8
    # With no noise and a surprise near 4%, the reserves gain about 2.2 in all
    z = run_model(q; years = n, seed = 2)
    @test abs(m(z.net[1.035 .<= f .<= 1.045, j + 1]) + 2.2) < 0.15
  end
  @testset "switched off, market risk has no column and the others are unchanged" begin
    # Switched off, market has no column and the others are unchanged;
    # without reserves there is no market_reserves
    for (w, gone) in ((["market"], ["market_assets", "market_reserves"]),
                      (["reserve"], ["reserve_property", "reserve_liability", "market_reserves"]))
      off = run_model(a; years = n, seed = 2, without = w)
      @test off.classes == filter(c -> !(c in gone), on.classes)
      @test same_columns(off, on)
    end
  end
  @testset "the run is the same in one task or seven, and without takes market" begin
    @test same_in_one_task_or_seven(a)
    @test CapitalModel.check_without(["inflation", "reserve", "market"]) === nothing
  end
end

@testset "reinsurer default" begin
  a = data_assumptions()
  @test [a["credit.default_probability"], a["credit.default_probability_stressed"],
         a["credit.loss_given_default"]] == [0.01, 0.05, 0.5]
  fail(p, s) = with(a, "credit.default_probability" => p, "credit.default_probability_stressed" => s)
  dl(b, cat, rec) = CapitalModel.default_losses(b, cat, rec; seed = 1)
  @testset "a failed reinsurer costs half the recovery, at the stressed probability from a catastrophe of 70" begin
    # Recoveries of 40 and 28 with a failure cost 20 and 14; without one, 0
    @test dl(fail(1.0, 1.0), [82.0, 58.0, 20.0], [40.0, 28.0, 0.0]) == [20, 14, 0]
    @test dl(fail(0.0, 0.0), [82.0, 58.0], [40.0, 28.0]) == [0, 0]
    # The stressed probability applies at a catastrophe loss of 70, and not at 69
    @test dl(fail(0.0, 1.0), [70.0, 69.0], [40.0, 39.0]) == [20, 0]
    @test dl(fail(1.0, 0.0), [70.0, 69.0], [40.0, 39.0]) == [0, 19.5]
    @test refusal(() -> dl(a, [70.0], [40.0, 1.0])) == "need one recovery per year (1), got 2"
  end
  @testset "each year fails on its own draw, however the work is split" begin
    # Each year fails on its own draw, however the work is split
    n = 20_000
    cat = 100 .* rand(Xoshiro(3), n)
    rec = recovery.(Layer(30, 40), cat)
    x = CapitalModel.default_losses(a, cat, rec; seed = 4, ntasks = 1)
    @test x == CapitalModel.default_losses(a, cat, rec; seed = 4, ntasks = 7)
    h = CapitalModel.default_losses(fail(0.3, 0.3), cat, rec; seed = 4)[rec .> 0]
    @test abs(m(h .> 0) - 0.3) < 0.03
  end
  @testset "in the model the column is gross 0 and net the lost half of the recovery, 0 without the cover" begin
    # In the model: gross 0, net the lost half of the year's recovery
    s = simulate_losses(a; years = 4000, seed = 2)
    r = recovery.(Layer(30, 40), s.catastrophe[:, 1])
    y = run_model(fail(1.0, 1.0); years = 4000, seed = 2)
    j = column(y, "default")
    @test j !== nothing && all(==(0), y.gross[:, j])
    @test y.net[:, j] ≈ r ./ 2
    # With --no-cover the column is zero
    @test all(==(0), run_model(fail(1.0, 1.0); years = 4000, seed = 2, cover = false).net[:, j])
  end
  @testset "switched off, default has no column; the link, inflation and the task split do not move it" begin
    # Switched off: no column, and the others unchanged; not moved by the link or inflation
    on = run_model(a; years = 4000, seed = 2)
    off = run_model(a; years = 4000, seed = 2, without = ["default"])
    @test off.classes == filter(!=("default"), on.classes)
    @test same_columns(off, on)
    # The column is looked up in each run: the risks switched off move it
    default_of(z) = z.net[:, column(z, "default")]
    for w in (["inflation"], ["inflation", "reserve", "market"])
      @test default_of(run_model(a; years = 4000, seed = 2, without = w)) == default_of(on)
    end
    @test default_of(run_model(a; years = 4000, seed = 2, link = Comonotone())) == default_of(on)
    @test same_in_one_task_or_seven(a)
  end
end

@testset "operational risk" begin
  a = data_assumptions()
  @test [a["operational.frequency"], a["operational.typical_cost"], a["operational.severe_cost"],
         a["operational.catastrophe_multiplier"]] == [0.1, 3, 15, 2]
  one = "operational.catastrophe_multiplier" => 1.0
  on = run_model(a; years = 4000, seed = 2)
  @testset "the cost of a failure is lognormal with median 3 and 95th percentile 15" begin
    # Half of all failures cost less than 3, and one in twenty more than 15
    d = CapitalModel.operational_cost(a)
    @test quantile(d, 0.5) ≈ 3 && quantile(d, 0.95) ≈ 15
    @test refusal(() -> CapitalModel.operational_cost(with(a, "operational.severe_cost" => 3))) == "assumptions: operational.severe_cost (3.0) must be above operational.typical_cost (3.0)"
    @test refusal(() -> CapitalModel.operational_cost(with(a, "operational.typical_cost" => 0))) == "assumptions: operational.typical_cost must be above 0, got 0.0"
  end
  @testset "with the multiplier at 1 the VaR is about 15.5 and the mean as the formula" begin
    # With the multiplier at 1: about 15.5 at 1 in 200 (section 6.7)
    x = CapitalModel.operational_losses(with(a, one), zeros(400_000); seed = 3)
    @test abs(value_at_risk(x, 0.995) - 15.46) < 0.8
    # The mean: frequency times the mean cost, exp(sigma^2 / 2) times the typical cost
    sigma = log(a["operational.severe_cost"] / a["operational.typical_cost"]) / 1.645
    @test abs(m(x) / (a["operational.frequency"] * a["operational.typical_cost"] * exp(sigma^2 / 2)) - 1) < 0.03
    @test minimum(x) == 0 && abs(m(x .> 0) - (1 - exp(-0.1))) < 0.003
  end
  @testset "a year with a catastrophe has twice the failures, however the work is split" begin
    # Twice as many failures in a year with a catastrophe loss
    n = 200_000
    cat = repeat([0.0, 5.0], n ÷ 2)
    y = CapitalModel.operational_losses(a, cat; seed = 3)
    @test abs(m(y[cat .> 0] .> 0) - (1 - exp(-0.2))) < 0.005
    @test abs(m(y[cat .== 0] .> 0) - (1 - exp(-0.1))) < 0.004
    @test CapitalModel.operational_losses(with(a, one), cat; seed = 3) != y
    @test CapitalModel.operational_losses(a, cat[1:300]; seed = 3, ntasks = 1) ==
          CapitalModel.operational_losses(a, cat[1:300]; seed = 3, ntasks = 7)
  end
  @testset "in the model the last column, gross equal to net and never below 0" begin
    # In the model: the last column, gross equal to net, never below 0
    j = column(on, "operational")
    @test on.classes == ["property", "liability", "reserve_property", "reserve_liability",
                         "market_assets", "market_reserves", "default", "operational"]
    @test on.gross[:, j] == on.net[:, j] && minimum(on.net[:, j]) == 0
    s = simulate_losses(a; years = 4000, seed = 2)
    @test on.net[:, j] == CapitalModel.operational_losses(a, s.catastrophe[:, 1]; seed = 2)
  end
  @testset "switched off, operational has no column and the others are unchanged" begin
    # Switched off: no column, and the others unchanged
    off = run_model(a; years = 4000, seed = 2, without = ["operational"])
    @test off.classes == on.classes[1:(end - 1)]
    @test same_columns(off, on)
    @test same_in_one_task_or_seven(a)
    @test CapitalModel.check_without(CapitalModel.RISKS) === nothing
  end
end

@testset "summary capital and allocations of a 100,000-year run are within 0.051 of the pinned figures" begin
  a = data_assumptions()
  c = Dict(CapitalModel.capital_summary(a, run_model(a; years = 100_000, seed = 2026)))
  # The defaults' headline figures (100,000 years, seed 2026), as README.md gives
  # them under "With every risk on". They change only with a deliberate change
  # to the model or to the assumptions; update README.md with them.
  pins = ["required_capital_var995" => 109.4,
          "required_capital_tvar995" => 140.1,
          "allocated_tvar995_property" => 53.8,
          "allocated_tvar995_liability" => 56.0,
          "allocated_tvar995_reserve_property" => 4.5,
          "allocated_tvar995_reserve_liability" => 17.1,
          "allocated_tvar995_market_assets" => 7.2,
          "allocated_tvar995_market_reserves" => -2.0,
          "allocated_tvar995_default" => 0.8,
          "allocated_tvar995_operational" => 2.6]
  for (k, v) in pins
    @test isapprox(c[k], v; atol = 0.051)
  end
end

@testset "large and catastrophe loss standard deviations are within 6% of the Poisson-lognormal formula" begin
  a = data_assumptions()
  s = simulate_losses(a; years = 100_000, seed = 1)
  # A Poisson count of lognormal sizes: variance lambda mu^2 (1 + cv^2)
  for (x, k) in ((s.large[:, 1], "loss.property.large"), (s.catastrophe[:, 1], "loss.property.catastrophe"),
                 (s.large[:, 2], "loss.liability.large"))
    lambda, mu, cv = a[k * ".frequency"], a[k * ".severity_mean"], a[k * ".severity_cv"]
    @test abs(sd(x) / sqrt(lambda * mu^2 * (1 + cv^2)) - 1) < 0.06
  end
end

@testset "capital summary uses net losses" begin
  a = data_assumptions()
  # 200 years: property gross 300 every year and net the year's number; liability 0
  gross = hcat(fill(300.0, 200), zeros(200))
  net = hcat(collect(1.0:200.0), zeros(200))
  v = Dict(CapitalModel.capital_summary(a, Years(["property", "liability"], gross, net)))
  @test v["var995"] ≈ 199
  @test v["tvar995"] ≈ 200
  @test v["allocated_tvar995_property"] ≈ 150
  @test v["allocated_var995_property"] ≈ 149
end

@testset "random streams are unlinked" begin
  a = data_assumptions()
  n = 100_000
  ops = with(a, "operational.frequency" => 1.0, "operational.catastrophe_multiplier" => 1.0)
  credit = with(a, "credit.default_probability" => 0.5, "credit.default_probability_stressed" => 0.5)
  @test ops["operational.frequency"] == 1 && credit["operational.frequency"] == a["operational.frequency"]
  # Values, or failed / not failed: ranks would go wrong on the tied zeros
  x = [inflation_factors(a; years = n, seed = 2),
       CapitalModel.yield_changes(a, nothing; years = n, seed = 2),
       Float64.(CapitalModel.operational_losses(ops, zeros(n); seed = 2) .> 0),
       Float64.(CapitalModel.default_losses(credit, fill(50.0, n), fill(20.0, n); seed = 2) .> 0)]
  for i in 1:4, j in (i + 1):4
    @test abs(cor(x[i], x[j])) < 0.015
  end
end

@testset "at a yield above expected inflation each reserve column's mean is near 0 (within 0.25)" begin
  a = data_assumptions()
  b = with(a, "economy.yield" => 0.05)
  @test b["economy.yield"] != b["economy.expected_inflation"]
  # The opening reserve is discounted as the rows are, so each column's mean is about 0
  y = run_model(b; years = 20_000, seed = 2, without = ["inflation", "market"])
  for c in ("reserve_property", "reserve_liability")
    @test abs(m(y.net[:, column(y, c)])) < 0.25
  end
end

@testset "default and market_reserves columns equal recomputation from catastrophes, recoveries, reserve rows" begin
  a = data_assumptions()
  b = with(a, "credit.default_probability" => 0.3, "credit.default_probability_stressed" => 1.0)
  n = 4000
  y = run_model(b; years = n, seed = 2, without = ["inflation"])
  net_of(c) = y.net[:, column(y, c)]
  # The run passes the year's catastrophe loss and recovery to default_losses
  s = simulate_losses(b; years = n, seed = 2)
  rec = recovery.(Layer(30, 40), s.catastrophe[:, 1])
  @test count(>=(70), s.catastrophe[:, 1]) > 0
  @test net_of("default") == CapitalModel.default_losses(b, s.catastrophe[:, 1], rec; seed = 2)
  # market_reserves: the change in value, when the yield moves, of the rows linked to each year
  r = load_reserves(b)
  dy = CapitalModel.yield_changes(b, nothing; years = n, seed = 2)
  want = zeros(n)
  for (name, t) in (("property", r.property), ("liability", r.liability))
    rows = simulate_reserve(t; years = n, seed = 2, name = name)
    v = [value_payments(b, view(rows, i, :)) for i in 1:n]
    res = net_of("reserve_" * name)
    opening = value_payments(b, CapitalModel.expected_payments(t))
    @test isapprox(sort(res), sort(v) .- opening; atol = 1e-9)
    # Sorted, the column and the rows' values pair each year with its row
    linked = zeros(Int, n)
    linked[sortperm(res)] = sortperm(v)
    for i in 1:n
      row = view(rows, linked[i], :)
      want[i] += value_payments(b, row; yield_change = dy[i]) - value_payments(b, row)
    end
  end
  @test all(isapprox.(net_of("market_reserves"), want; atol = 1e-9))
end

@testset "reserve columns follow their own links: rho 1 matches property ranks, rho 0 leaves liability near 0" begin
  a = data_assumptions()
  b = with(a, "link.reserve_property.rho" => 1.0, "link.reserve_liability.rho" => 0.0)
  y = run_model(b; years = 4000, seed = 2, without = ["inflation"])
  @test rk(y.net[:, column(y, "reserve_property")]) == rk(y.gross[:, column(y, "property")])
  @test abs(cor(rk(y.net[:, column(y, "reserve_liability")]), rk(y.gross[:, column(y, "liability")]))) < 0.06
end

# Run a script of the repository in a new Julia process, with the repository's
# project, and return its exit status, standard output and standard error, and
# whether it timed out. A script given by an absolute path is run from that path
# (joinpath keeps an absolute last part). A run still going after `timeout`
# seconds is killed, so that a hung script fails its test instead of hanging the
# suite: it then has `timed_out` set, a status of 128 plus the signal (as a shell
# reports it, never 0) and a last line of `err` saying so. The default is
# generous: the whole suite, every script run included, takes about a minute.
# Only the Julia process started here is killed: a script that started a process
# of its own which kept the output open would still hang (none of them does).
function run_script(script, args...; timeout = 600)
  root = pkgdir(CapitalModel)
  out, err = IOBuffer(), IOBuffer()
  cmd = `$(Base.julia_cmd()) --project=$root $(joinpath(root, "scripts", script)) $(collect(String, args))`
  p = run(pipeline(ignorestatus(cmd); stdout = out, stderr = err); wait = false)
  timed_out = Ref(false)
  timer = Timer(timeout) do _
    if process_running(p)
      timed_out[] = true
      kill(p, Base.SIGKILL)
    end
  end
  wait(p)
  close(timer)
  status = p.termsignal == 0 ? p.exitcode : 128 + p.termsignal
  e = String(take!(err))
  timed_out[] && (e *= "\nrun_script: $script killed after $timeout s")
  (status = status, out = String(take!(out)), err = e, timed_out = timed_out[])
end

# The run of run_model.jl with --link, --no-cover and --without together. The
# link is not the assumed one (gaussian), so that each of the three options
# changes the figures.
set_run_out = joinpath(mktempdir(), "set")
set_run = ("run_model.jl", "--years", "200", "--seed", "1", "--link", "comonotone", "--no-cover",
           "--without", "market,operational", "--out", set_run_out)

# The usage errors of run_model.jl: the arguments, and the message that follows
# "run_model.jl: " on standard error before the usage.
run_model_usage_errors = [
  (("--link", "bad"), "unknown link bad"),
  (("--without", "nope"), "unknown risk \"nope\""),
  (("--bogus",), "unknown option --bogus"),
  (("--years",), "--years needs a value"),
  (("--years", "200", "--out", "--no-cover"), "--out needs a directory, got --no-cover"),
  (("--years", "0"), "--years must be at least 1")]

# The script runs that the testsets below check are started together, each in a
# process of its own, at most as many at a time as the tests have threads. Each
# testset then waits for its own runs, so a failure is reported under its script.
# Only the two run_model.jl runs with --out write files, each into a new directory.
run_out = joinpath(mktempdir(), "run")
# An --out that names an existing file, and one in which no file can be made
# (/proc takes no new file, with or without root, so the test does not rely
# on file permissions); Linux only, as the tests always run in a Linux container.
out_file = let p = tempname(); write(p, "not a directory\n"); p end
# Two more hold one output file that cannot be written, as it is a directory, and
# the other, as an earlier run left it.
out_blocked = [(dir = mktempdir(), blocked = b, kept = k) for (b, k) in (("years.csv", "run.toml"), ("run.toml", "years.csv"))]
for (dir, blocked, kept) in out_blocked
  mkdir(joinpath(dir, blocked))
  write(joinpath(dir, kept), "an earlier run\n")
end
out_refusals = [("run_model.jl", "--years", "200", "--out", dir) for dir in (out_file, "/proc", first.(out_blocked)...)]
# The other runs, each argument list written once: the testsets fetch a run by
# the same name.
default_run = ("run_model.jl", "--years", "200", "--seed", "1", "--out", run_out)
bad_years_run = ("run_model.jl", "--years", "x")
links_table_run = ("compare_links.jl", "--table")
links_run = ("compare_links.jl", "--years", "200", "--seed", "1")
links_bogus_run = ("compare_links.jl", "--bogus")
reserve_run = ("reserve_risk.jl", "--years", "200", "--seed", "1")
reserve_one_year_run = ("reserve_risk.jl", "--years", "1")
# --table with --years or --seed, in either order
table_refusals = (("compare_links.jl", "--table", "--years", "10"), ("compare_links.jl", "--years", "10", "--table"),
                  ("compare_links.jl", "--table", "--seed", "3"), ("compare_links.jl", "--seed", "3", "--table"))
script_slots = Base.Semaphore(Threads.nthreads())
script_runs = Dict(call => @async(Base.acquire(() -> run_script(call...), script_slots)) for call in (
  default_run,
  set_run,
  out_refusals...,
  bad_years_run,
  [("run_model.jl", args...) for (args, _) in run_model_usage_errors]...,
  links_table_run,
  links_run,
  links_bogus_run,
  reserve_run,
  reserve_one_year_run,
  table_refusals...))

# The result of one of the runs started above
script_run(call...) = fetch(script_runs[call])

# The `key value` lines that run_model.jl prints, as key => value.
printed_pairs(out) = [String(k) => parse(Float64, v) for (k, v) in split.(split(chomp(out), '\n'), ' ')]

# What run_model.jl prints for these settings, worked out with the library: the
# figures of capital_summary for the run, then the ends of the 95% ranges.
function run_model_figures(a; cover = true, kw...)
  y = run_model(a; cover = cover, kw...)
  r = simulation_range(a; cover = cover, kw...)
  [CapitalModel.capital_summary(a, y; cover = cover);
   ["var995_low" => r.var995[1], "var995_high" => r.var995[2],
    "tvar995_low" => r.tvar995[1], "tvar995_high" => r.tvar995[2]]]
end

# The assertions that the two run_model.jl testsets below share, for the run `r`
# of the script with the settings `kw` and --out `dir`: it succeeded, printed
# the figures of a library run with those settings, and wrote a years.csv that
# reads back as that run's years, numbered from 1.
function shows_library_run(r, dir, a; kw...)
  @test r.status == 0
  got, want = printed_pairs(r.out), run_model_figures(a; kw...)
  @test first.(got) == first.(want)
  # Each figure is printed to three decimals
  for ((k, v), (_, w)) in zip(got, want)
    @test abs(v - w) <= 0.0005 + 1e-9
  end
  # years.csv holds every number in full, so it reads back exactly, year by year
  ref = run_model(a; kw...)
  file = joinpath(dir, "years.csv")
  back = read_years(file)
  @test back.classes == ref.classes
  @test back.gross == ref.gross
  @test back.net == ref.net
  @test [parse(Int, split(l, ',')[1]) for l in readlines(file)[2:end]] == 1:kw[:years]
end

@testset "scripts/run_model.jl prints summary lines, writes years.csv and run.toml with hashes; bad usage exits 2" begin
  a = data_assumptions()
  n = 200                       # the years of default_run
  dir = run_out
  r = script_run(default_run...)
  @test r.status == 0
  # One `key value` line per figure of the summary, then the four ends of the ranges
  ref = run_model(a; years = n, seed = 1)
  names_ = [first.(CapitalModel.capital_summary(a, ref)); "var995_low"; "var995_high"; "tvar995_low"; "tvar995_high"]
  lines = split(chomp(r.out), '\n')
  @test length(lines) == length(names_)
  @test first.(split.(lines, ' ')) == names_
  @test all(l -> occursin(r"^[a-z0-9_]+ -?[0-9]+\.[0-9]{3}$", l), lines)
  # years.csv: a header with a gross and a net column per class, then every simulated year
  @test split(readline(joinpath(dir, "years.csv")), ',') ==
        ["year"; [c * s for c in ref.classes for s in ("_gross", "_net")]]
  @test countlines(joinpath(dir, "years.csv")) == n + 1
  # run.toml: what is needed to repeat the run, and the hashes of the data files
  meta = TOML.parsefile(joinpath(dir, "run.toml"))
  @test sort(collect(keys(meta))) == sort(["years", "seed", "link", "cover", "without", "julia_version",
    "code_version", "image", "assumptions_sha256", "triangle_property_sha256",
    "triangle_liability_sha256", "claims_inflation_sha256"])
  @test meta["years"] == n && meta["seed"] == 1 && meta["cover"] == true && meta["without"] == []
  @test meta["link"] == CapitalModel.link_spec(CapitalModel.assumed_link(a))
  @test meta["julia_version"] == string(VERSION)
  for f in ("assumptions.toml", "triangle_property.csv", "triangle_liability.csv", "claims_inflation.csv")
    @test meta[first(splitext(f)) * "_sha256"] == bytes2hex(sha256(read(joinpath(pkgdir(CapitalModel), "data", f))))
  end
  # A usage error exits with status 2 and prints the usage
  r = script_run(bad_years_run...)
  @test r.status == 2
  @test occursin("usage:", r.err)
  @test occursin("run_model.jl: --years needs a whole number, got x\nusage:", r.err)
  @test isempty(r.out)
end

@testset "scripts/run_model.jl prints the library's summary and range figures, and years.csv holds the library's years" begin
  a = data_assumptions()
  shows_library_run(script_run(default_run...), run_out, a; years = 200, seed = 1)
end

@testset "scripts/run_model.jl with --link, --no-cover and --without prints the figures of a library run with those settings and records them in run.toml" begin
  a = data_assumptions()
  # The link given differs from the assumed one, so that ignoring --link shows
  @test CapitalModel.link_spec(CapitalModel.assumed_link(a)) != "comonotone"
  link, w = CapitalModel.parse_link("comonotone"), ["market", "operational"]
  shows_library_run(script_run(set_run...), set_run_out, a; years = 200, seed = 1, link = link, cover = false, without = w)
  meta = TOML.parsefile(joinpath(set_run_out, "run.toml"))
  @test meta["link"] == "comonotone"
  @test meta["cover"] == false
  @test meta["without"] == w
  @test meta["years"] == 200 && meta["seed"] == 1
end

@testset "scripts/run_model.jl refuses an --out that is a file or cannot be written, or whose years.csv or run.toml cannot be, before simulating" begin
  for call in out_refusals
    r = script_run(call...)
    @test r.status != 0
    @test occursin("run_model.jl: --out " * call[end], r.err)
    @test isempty(r.out)          # nothing printed: no figure was worked out
  end
  @test read(out_file, String) == "not a directory\n"
  for (dir, blocked, kept) in out_blocked
    @test occursin(joinpath(dir, blocked), script_run("run_model.jl", "--years", "200", "--out", dir).err)
    @test read(joinpath(dir, kept), String) == "an earlier run\n"   # not truncated
    @test sort(readdir(dir)) == ["run.toml", "years.csv"]           # and no file left behind
  end
end

@testset "load_run_data records the hashes of the files as loaded, not as changed afterwards" begin
  files = ("assumptions.toml", "claims_inflation.csv", "triangle_property.csv", "triangle_liability.csv")
  d = mktempdir()
  for f in files
    cp(joinpath(CapitalModel.DATA_DIR, f), joinpath(d, f))
  end
  loaded = Dict(f => bytes2hex(sha256(read(joinpath(d, f)))) for f in files)
  r = CapitalModel.load_run_data(d)
  for f in files                # change every file after it was loaded
    open(io -> println(io, "\n# changed after loading"), joinpath(d, f), "a")
  end
  @test sort(collect(keys(r.hashes))) == sort([first(splitext(f)) * "_sha256" for f in files])
  for f in files
    @test r.hashes[first(splitext(f)) * "_sha256"] == loaded[f]
    @test r.hashes[first(splitext(f)) * "_sha256"] != bytes2hex(sha256(read(joinpath(d, f))))
  end
  a = data_assumptions()        # what was parsed is the data the other readers load
  @test r.assumptions.entries == a.entries
  ref = load_reserves(a)
  for c in (:property, :liability)
    @test isequal(getfield(r.reserves, c).paid, getfield(ref, c).paid)
    @test getfield(r.reserves, c).tail == getfield(ref, c).tail
    @test getfield(r.reserves, c).latest_origin_year == getfield(ref, c).latest_origin_year
  end
end

@testset "scripts/run_model.jl exits 2 with the usage and its own message for a bad link, an unknown risk or option, a missing value, --years 0 or an option as --out" begin
  for (args, message) in run_model_usage_errors
    r = script_run("run_model.jl", args...)
    @test r.status == 2
    @test occursin("usage:", r.err)
    @test occursin("run_model.jl: " * message, r.err)
    @test isempty(r.out)
  end
  @test !ispath("--no-cover")   # the scripts run in this directory: none was made
end

@testset "run_script kills a script still running after its timeout and gives a failing status" begin
  mktempdir() do d
    p = joinpath(d, "hangs.jl")
    write(p, "sleep(600)\n")
    started = time()
    r = run_script(p; timeout = 5)
    @test r.timed_out
    @test r.status != 0
    @test occursin("killed after 5 s", r.err)
    @test time() - started < 120
  end
end

@testset "scripts/compare_links.jl prints in every row the library's capital, allocations and standalone figures" begin
  # Each figure is printed to one decimal
  within(row, w) = length(row) == 7 && all(abs.(parse.(Float64, row[3:7]) .- w) .<= 0.05 + 1e-9)
  # --table: the twenty years at 90%, with net premiums of 50 and 40
  premiums, p = [50.0, 40.0], 0.9
  figures(net) = [required_capital(vec(sum(net; dims = 2)), sum(premiums), p); allocated_capital(net, premiums, p)]
  standalone = [tail_value_at_risk(twenty_years.net[:, j], p) for j in 1:2]
  n = 20_000
  independent = sum(figures(link_years(twenty_years, Independent(); seed = s).net) for s in 1:n) ./ n
  want = [("table", figures(twenty_years.net)),
          ("countermonotone", figures(link_years(twenty_years, Countermonotone(); seed = 1).net)),
          ("independent_mean", independent),
          ("comonotone", figures(link_years(twenty_years, Comonotone(); seed = 1).net))]
  rows = [split(l, ',') for l in split(chomp(script_run(links_table_run...).out), '\n')[2:end]]
  @test length(rows) == length(want)
  for (row, (name, f)) in zip(rows, want)
    @test row[1] == name && row[2] == "tvar90"
    @test within(row, [f; standalone])
  end
  # A run of the model per link, every risk but premium risk left out
  a = data_assumptions()
  net = CapitalModel.net_premiums(a)
  q = CapitalModel.CONFIDENCE
  want = Tuple{String, String, Vector{Float64}}[]
  for spec in ("countermonotone", "independent", "gaussian:0.25", "t:0.25:5", "comonotone")
    y = run_model(a; years = 200, seed = 1, link = CapitalModel.parse_link(spec), without = copy(CapitalModel.RISKS))
    total = vec(sum(y.net; dims = 2))
    for (measure, level) in (("tvar90", 0.9), ("tvar995", q))
      push!(want, (spec, measure, [required_capital(total, sum(net), level); allocated_capital(y.net, net, level);
                                   [tail_value_at_risk(y.net[:, j], level) for j in 1:2]]))
    end
    push!(want, (spec, "var995", [required_capital(total, sum(net), q; measure = :var); allocated_var_capital(y.net, net, q);
                                  [value_at_risk(y.net[:, j], q) for j in 1:2]]))
  end
  rows = [split(l, ',') for l in split(chomp(script_run(links_run...).out), '\n')[2:end]]
  @test length(rows) == length(want)
  for (row, (spec, measure, w)) in zip(rows, want)
    @test row[1] == spec && row[2] == measure
    @test within(row, w)
  end
end

@testset "scripts/compare_links.jl prints table and run rows with the header; usage error exits 2" begin
  header = "link,measure,required_capital,property,liability,property_standalone,liability_standalone"
  # The twenty-year table at 90%; its first row is the figures of
  # "the twenty years give the hand-computed VaR, TVaR, capital and allocation at 90%"
  r = script_run(links_table_run...)
  @test r.status == 0
  lines = split(chomp(r.out), '\n')
  @test lines[1] == header
  @test length(lines) == 1 + 4
  @test [split(l, ',')[1] for l in lines[2:end]] == ["table", "countermonotone", "independent_mean", "comonotone"]
  @test all(l -> length(split(l, ',')) == 7 && split(l, ',')[2] == "tvar90", lines[2:end])
  @test lines[2] == "table,tvar90,39.5,24.0,15.5,80.0,67.5"
  # One model run per link, each read at three measures
  r = script_run(links_run...)
  @test r.status == 0
  lines = split(chomp(r.out), '\n')
  @test lines[1] == header
  @test length(lines) == 1 + 5 * 3
  links = ["countermonotone", "independent", "gaussian:0.25", "t:0.25:5", "comonotone"]
  @test [Tuple(split(l, ',')[1:2]) for l in lines[2:end]] ==
        [(l, m) for l in links for m in ("tvar90", "tvar995", "var995")]
  @test all(l -> length(split(l, ',')) == 7, lines[2:end])
  # A usage error exits with status 2 and prints the usage
  r = script_run(links_bogus_run...)
  @test r.status == 2
  @test occursin("usage:", r.err)
  @test occursin("compare_links.jl: unknown option --bogus\nusage:", r.err)
  @test isempty(r.out)
end

@testset "scripts/reserve_risk.jl prints class and view rows, reserves match, sds add; usage error exits 2" begin
  res = load_reserves(data_assumptions())
  r = script_run(reserve_run...)
  @test r.status == 0
  lines = split(chomp(r.out), '\n')
  @test lines[1] == "class,view,reserve,formula_sd,simulated_sd,simulated_mean,var995"
  @test length(lines) == 1 + 6
  rows = [split(l, ',') for l in lines[2:end]]
  @test all(x -> length(x) == 7, rows)
  @test [(x[1], x[2]) for x in rows] ==
        [(c, v) for c in ("property", "liability", "together") for v in ("one_year", "ultimate")]
  # The opening reserves are the chain ladder's, and together adds the two classes
  # (each figure is printed to three decimals)
  num(x, j) = parse(Float64, x[j])
  R = [sum(chain_ladder(res.property).reserves), sum(chain_ladder(res.liability).reserves)]
  @test all(x -> occursin(r"^-?[0-9]+\.[0-9]{3}$", x[3]), rows)
  @test all(abs.(num.(rows, 3) .- [R[1], R[1], R[2], R[2], sum(R), sum(R)]) .<= 0.0005 + 1e-9)
  # Independent classes: the formula's variances add
  for k in 1:2
    @test abs(num(rows[4 + k], 4) - hypot(num(rows[k], 4), num(rows[2 + k], 4))) <= 0.002
  end
  # A usage error exits with status 2 and prints the usage
  r = script_run(reserve_one_year_run...)
  @test r.status == 2
  @test occursin("usage:", r.err)
  @test occursin("reserve_risk.jl: --years must be at least 2\nusage:", r.err)
  @test isempty(r.out)
end

@testset "scripts/reserve_risk.jl prints in every row the library's formula error and the simulated sd, mean and 99.5% VaR" begin
  res = load_reserves(data_assumptions())
  n = 200
  # (formula sd, simulated losses) by class and view, then together, as the
  # classes are independent: the variances add and the losses year by year
  want = Tuple{String, String, Float64, Float64, Vector{Float64}}[]
  for (name, t) in (("property", res.property), ("liability", res.liability))
    reserve = sum(chain_ladder(t).reserves)
    one = vec(sum(simulate_reserve(t; years = n, seed = 1, name = name); dims = 2)) .- reserve
    ult = simulate_ultimate(t; years = n, seed = 1, name = name) .- reserve
    push!(want, (name, "one_year", reserve, merz_wuthrich_errors(t).total, one))
    push!(want, (name, "ultimate", reserve, mack_errors(t).total, ult))
  end
  for (k, view) in enumerate(("one_year", "ultimate"))
    push!(want, ("together", view, want[k][3] + want[2 + k][3], hypot(want[k][4], want[2 + k][4]), want[k][5] .+ want[2 + k][5]))
  end
  rows = [split(l, ',') for l in split(chomp(script_run(reserve_run...).out), '\n')[2:end]]
  @test length(rows) == length(want)
  # Each figure is printed to three decimals
  for (row, (c, v, reserve, fsd, x)) in zip(rows, want)
    @test row[1] == c && row[2] == v
    @test near(parse.(Float64, row[3:7]), [reserve, fsd, sd(x), m(x), value_at_risk(x, CapitalModel.CONFIDENCE)], 0.0005 + 1e-9)
  end
end

@testset "reserves passed to run_model change new business and reserve columns; same ones agree; files found" begin
  a = data_assumptions()
  r = load_reserves(a)
  # Every paid amount after the first development year raised by 30%
  raised(t) = Triangle(hcat(t.paid[:, 1], 1.3 .* t.paid[:, 2:end]); tail = t.tail)
  q = (property = raised(r.property), liability = raised(r.liability))
  base = run_model(a; years = 300, seed = 4)
  @test base.classes == ["property", "liability", "reserve_property", "reserve_liability",
                         "market_assets", "market_reserves", "default", "operational"]
  same = run_model(a; years = 300, seed = 4, reserves = r)
  @test same.gross == base.gross && same.net == base.net
  other = run_model(a; years = 300, seed = 4, reserves = q)
  gross_of(y, c) = y.gross[:, column(y, c)]
  # New business is inflated over the triangles' payment patterns
  @test gross_of(other, "property") != gross_of(base, "property")
  @test gross_of(other, "liability") != gross_of(base, "liability")
  # The reserve columns are the triangles' one-year losses
  @test gross_of(other, "reserve_property") != gross_of(base, "reserve_property")
  @test gross_of(other, "reserve_liability") != gross_of(base, "reserve_liability")
  # With inflation and market risk off, each reserve column is the bootstrap's
  # rows of the triangles given, valued, less the opening value, in linked order
  for (given, rs) in (("as loaded", r), ("raised", q))
    unlinked = run_model(a; years = 300, seed = 4, reserves = rs, without = ["inflation", "market"])
    for (name, t) in (("property", rs.property), ("liability", rs.liability))
      rows = simulate_reserve(t; years = 300, seed = 4, name = name)
      opening = value_payments(a, CapitalModel.expected_payments(t))
      @test isapprox(sort(gross_of(unlinked, "reserve_" * name)),
                     sort([value_payments(a, rows[i, :]) - opening for i in 1:300]); atol = 1e-9)
    end
  end
  # Without the risks that use the triangles, the losses do not depend on them
  w = ["inflation", "reserve", "market"]
  @test run_model(a; years = 300, seed = 4, without = w, reserves = q).net ==
        run_model(a; years = 300, seed = 4, without = w).net
  x = simulation_range(a; years = 300, seed = 4, batches = 3)
  @test simulation_range(a; years = 300, seed = 4, batches = 3, reserves = r) == x
  @test simulation_range(a; years = 300, seed = 4, batches = 3, reserves = q) != x
  # The files that load_reserves reads are those whose hashes run.toml records
  f = CapitalModel.reserve_files()
  @test sort(collect(basename.(values(f)))) ==
        ["claims_inflation.csv", "triangle_liability.csv", "triangle_property.csv"]
  mktempdir() do d
    foreach(p -> cp(p, joinpath(d, basename(p))), f)
    s = load_reserves(a; dir = d)
    @test isequal(s.property.paid, r.property.paid)
    @test isequal(s.liability.paid, r.liability.paid)
  end
end

@testset "read_years says where a bad cell is" begin
  mktempdir() do d
    p = joinpath(d, "y.csv")
    write(p, "year,a_gross,a_net\n\n1,5,4\n\n2,6,abc\n")
    m = refusal(() -> read_years(p))
    @test m !== nothing && occursin(p, m) && occursin("line 5,", m) && occursin("column 3 (a_net)", m) && occursin("\"abc\"", m)
    write(p, "year,a_gross,a_net\n\n1,x,4\n")
    m = refusal(() -> read_years(p))
    @test m !== nothing && occursin("line 3,", m) && occursin("column 2 (a_gross)", m)
    write(p, "year,a_gross,a_net\n1,5,4\n\n2,5\n")
    m = refusal(() -> read_years(p))
    @test m !== nothing && occursin(p, m) && occursin("line 4 has 2 fields", m)
    # The year column is read past
    write(p, "year,a_gross,a_net\nfoo,5,4\n")
    @test read_years(p).net == [4.0;;]
  end
end

@testset "read_triangle says where a bad cell is" begin
  mktempdir() do d
    p = joinpath(d, "t.csv")
    write(p, "# c\n\norigin_year,paid_1,paid_2\n\n2000,1,2\n# c\n2001,xyz,\n")
    m = refusal(() -> read_triangle(p))
    @test m !== nothing && occursin(p, m) && occursin("line 7,", m) && occursin("column 2 (paid_1)", m) && occursin("\"xyz\"", m)
    write(p, "# c\norigin_year,paid_1,paid_2\n\n2000,1\n")
    m = refusal(() -> read_triangle(p))
    @test m !== nothing && occursin(p, m) && occursin("line 4 has 2 fields", m)
  end
end

@testset "read_triangle keeps consecutive oldest-first whole origin years; its errors name the file, a bad tail's does not" begin
  rows(y1, y2, y3) = "origin_year,paid_1,paid_2,paid_3\n$y1,50,75,90\n$y2,60,90,\n$y3,56,,\n"
  mktempdir() do d
    p = joinpath(d, "t.csv")
    write(p, rows(2000, 2001, 2002))
    t = read_triangle(p)
    @test t.latest_origin_year == 2002
    @test Triangle(t.paid).latest_origin_year === nothing
    write(p, rows(2001, 2000, 2002))
    @test refusal(() -> read_triangle(p)) == "$p: line 3: origin year 2000 comes after 2001; the years must be oldest first"
    write(p, rows(2002, 2001, 2000))
    @test refusal(() -> read_triangle(p)) == "$p: line 3: origin year 2001 comes after 2002; the years must be oldest first"
    write(p, rows(2000, 2001, 2003))
    @test refusal(() -> read_triangle(p)) == "$p: line 4: origin year 2003 follows 2001; the years must be consecutive"
    write(p, rows(2000, 2001, 2001))
    @test refusal(() -> read_triangle(p)) == "$p: line 4 repeats origin year 2001"
    write(p, rows(2000, "2001.5", 2002))
    @test refusal(() -> read_triangle(p)) == "$p: line 3, column 1 (origin_year): \"2001.5\" is not a whole number"
    write(p, rows(2000, "x", 2002))
    @test refusal(() -> read_triangle(p)) == "$p: line 3, column 1 (origin_year): \"x\" is not a whole number"
    # The Triangle constructor's errors, as read from a file
    write(p, "origin_year,paid_1,paid_2\n2000,1,2\n2001,-1,\n")
    @test refusal(() -> read_triangle(p)) == "$p: cell (2, 1) must be a positive number, got -1.0"
    write(p, "origin_year,paid_1,paid_2\n2000,1,2\n2001,1,\n2002,1,\n")
    @test refusal(() -> read_triangle(p)) == "$p: a triangle must be square, got 3 by 2"
    write(p, "origin_year,paid_1,paid_2\n2000,1,2\n2001,1,2\n")
    @test refusal(() -> read_triangle(p)) == "$p: cell (2, 2) is in the future and must be NaN"
    # A bad tail comes from the assumptions, not the file
    write(p, rows(2000, 2001, 2002))
    @test refusal(() -> read_triangle(p; tail = 0.5)) == "tail must be a finite number of at least 1, got 0.5"
  end
end

@testset "restate needs rates ending in the triangle's latest origin year and keeps that year" begin
  mktempdir() do d
    p = joinpath(d, "t.csv")
    write(p, "origin_year,paid_1,paid_2,paid_3\n2000,50,75,90\n2001,60,90,\n2002,56,,\n")
    t = read_triangle(p)
    rates_to(last_year) = Dict(y => 0.02 for y in 1995:last_year)
    u = CapitalModel.restate(t, rates_to(2002))
    @test u.latest_origin_year == 2002 && u.tail == t.tail
    for s in (t, u)
      @test refusal(() -> CapitalModel.restate(s, rates_to(2001))) ==
            "the rates end in calendar year 2001, but the triangle's latest origin year is 2002"
      @test refusal(() -> CapitalModel.restate(s, rates_to(2003))) ==
            "the rates end in calendar year 2003, but the triangle's latest origin year is 2002"
    end
    # A triangle built from a matrix has no origin year: the rates' last year is taken
    v = CapitalModel.restate(Triangle(t.paid), Dict(y => 0.02 for y in 1:10))
    @test v.latest_origin_year === nothing
    @test isequal(v.paid, u.paid)
  end
end

@testset "read_rates says where a bad line is" begin
  mktempdir() do d
    p = joinpath(d, "r.csv")
    write(p, "# c\ncalendar_year,rate\n\n2000,0.1\n2001,pq\n")
    m = refusal(() -> rates(p))
    @test m !== nothing && occursin(p, m) && occursin("line 5,", m) && occursin("column 2 (rate)", m) && occursin("\"pq\"", m)
    write(p, "calendar_year,rate\n\nzz,0.1\n")
    m = refusal(() -> rates(p))
    @test m !== nothing && occursin("line 3,", m) && occursin("column 1 (calendar_year)", m) && occursin("\"zz\"", m)
    write(p, "calendar_year,rate\n\n2000\n")
    m = refusal(() -> rates(p))
    @test m !== nothing && occursin(p, m) && occursin("line 3 has 1 fields", m)
    # A repeated year
    write(p, "# c\ncalendar_year,rate\n2000,0.1\n\n2000,0.2\n")
    m = refusal(() -> rates(p))
    @test m !== nothing && occursin(p, m) && occursin("line 5 repeats calendar year 2000", m)
    # A rate of -1 or less, or not finite
    for bad in ("-1", "-1.5", "NaN", "Inf")
      write(p, "calendar_year,rate\n\n2000,$bad\n")
      m = refusal(() -> rates(p))
      @test m !== nothing && occursin(p, m) && occursin("line 3:", m) && occursin("above -1", m)
    end
    write(p, "calendar_year,rate\n2000,-0.5\n2001,0.02\n")
    @test rates(p) == Dict(2000 => -0.5, 2001 => 0.02)
  end
end

@testset "load_reserves names the rates file and the triangle file when restate refuses them" begin
  a = data_assumptions()
  # A copy of the data files in a new directory, with the rates file changed by `f`
  function copied_data(f)
    local d = mktempdir()
    foreach(p -> cp(p, joinpath(d, basename(p))), CapitalModel.reserve_files())
    local p = joinpath(d, "claims_inflation.csv")
    write(p, f(read(p, String)))
    d
  end
  # Year 11 added to the rates: property's triangle, read first, ends in year 10
  d = copied_data(s -> rstrip(s) * "\n11,0.030\n")
  m = refusal(() -> load_reserves(a; dir = d))
  @test m == "$(joinpath(d, "claims_inflation.csv")) and $(joinpath(d, "triangle_property.csv")): " *
             "the rates end in calendar year 11, but the triangle's latest origin year is 10"
  # Year 1's rate gone: property's triangle needs only years 5 to 10, liability's all ten
  e = copied_data(s -> replace(s, r"^1,.*\n"m => ""))
  n = refusal(() -> load_reserves(a; dir = e))
  @test n == "$(joinpath(e, "claims_inflation.csv")) and $(joinpath(e, "triangle_liability.csv")): " *
             "need a rate for every calendar year from 1 to 10"
end

@testset "compare_links.jl refuses --table with --years or --seed" begin
  for call in table_refusals
    r = script_run(call...)
    @test r.status == 2
    i = findfirst("usage:", r.err)
    @test i !== nothing && occursin("alternatives", r.err[1:first(i) - 1]) && occursin("--table", r.err[1:first(i) - 1])
    @test isempty(r.out)
  end
end

# ---------------------------------------------------------------------------
# Input checks (#81): each broken input breaks one rule, and the message is checked
# ---------------------------------------------------------------------------

@testset "load_assumptions says what is wrong" begin
  # No list of tables
  for text in ("x = 1\n", "assumption = 1\n")
    p = tempname(); write(p, text)
    @test refusal(() -> load_assumptions(p)) == "$p: no [[assumption]] tables"
  end
  # One entry broken, in each way
  p, m = said(e -> (e[2] = 1)); @test m == "$p: assumption 2 is not a table"
  p, m = said(e -> delete!(e[2], "owner")); @test m == "$p: assumption 2 lacks the field owner"
  p, m = said(e -> delete!(e[3], "id")); @test m == "$p: assumption 3 lacks the field id"
  p, m = said(e -> (e[3]["id"] = 7)); @test m == "$p: assumption 3 has an id that is not text"
  p, m = said(e -> push!(e, copy(e[1]))); @test m == "$p: id own_funds is repeated"
  p, m = said(e -> push!(e, merge(copy(e[1]), Dict("id" => "own_fund")))); @test m == "$p: unknown id own_fund"
  p, m = said(e -> (e[1]["id"] = "own_fund")); @test m == "$p: unknown id own_fund"
  for f in ("unit", "owner", "reason", "disproof")
    p, m = said(e -> (e[1][f] = 7)); @test m == "$p: own_funds: $f must be text"
  end
  p, m = said(e -> (e[1]["alternatives"] = "none")); @test m == "$p: own_funds: alternatives must be an array"
  p, m = said(e -> (e[1]["invented"] = "yes")); @test m == "$p: own_funds: invented must be true or false"
  p, m = said(e -> delete!(entry(e, "plan.property.loss_ratio"), "gap_reason"))
  @test m == "$p: plan.property.loss_ratio: a plan loss ratio needs a gap_reason"
  p, m = said(e -> delete!(e[end], "gap_reason"))
  @test m == "$p: plan.liability.loss_ratio: a plan loss ratio needs a gap_reason"
  p, m = said(e -> deleteat!(e, 1)); @test m == "$p: id own_funds is missing"
  # The value rules, each id's own
  for v in (-1, true, Inf, "60")
    p, m = said(set("own_funds", v)); @test m == "$p: own_funds: value must be a number of at least 0, got $v"
  end
  p, m = said(set("link.type", "clayton"))
  @test m == "$p: link.type must be one of independent, gaussian, t, comonotone, countermonotone, got clayton"
  for id in ("link.rho", "link.reserve_property.rho", "link.reserve_liability.rho"), v in (1.5, -1.5, true)
    p, m = said(set(id, v)); @test m == "$p: $id must be a number between -1 and 1, got $v"
  end
  for id in ("credit.default_probability", "credit.default_probability_stressed", "credit.loss_given_default"),
      v in (1.5, -0.1, true)
    p, m = said(set(id, v)); @test m == "$p: $id must be a number between 0 and 1, got $v"
  end
  for v in (-0.1, 1.1, true)
    p, m = said(set("economy.inflation.carry_over", v))
    @test m == "$p: economy.inflation.carry_over must be a number between 0 and 1, got $v"
  end
  for v in (0.99, Inf, true)
    p, m = said(set("reserve.liability.tail_factor", v))
    @test m == "$p: reserve.liability.tail_factor must be a finite number of at least 1, got $v"
  end
  for v in (0, 0.09, Inf, true)
    p, m = said(set("link.degrees_of_freedom", v))
    @test m == "$p: link.degrees_of_freedom must be a finite number of at least 0.1, got $v"
  end
  # The operational costs, checked once every value has passed its own rule
  p, m = said(set("operational.typical_cost", 0)); @test m == "$p: operational.typical_cost must be above 0, got 0.0"
  p, m = said(set("operational.severe_cost", 3))
  @test m == "$p: operational.severe_cost (3.0) must be above operational.typical_cost (3.0)"
  p, m = said(set("operational.severe_cost", 2))
  @test m == "$p: operational.severe_cost (2.0) must be above operational.typical_cost (3.0)"
  # The bounds themselves are allowed
  for (id, v) in ("link.rho" => -1, "link.reserve_liability.rho" => 1, "credit.loss_given_default" => 0,
                  "credit.default_probability_stressed" => 1, "economy.inflation.carry_over" => 0,
                  "economy.inflation.carry_over" => 1, "reserve.liability.tail_factor" => 1,
                  "link.degrees_of_freedom" => 0.1, "own_funds" => 0)
    @test load_assumptions(changed(set(id, v)))[id] == v
  end
end

@testset "load_assumptions on malformed TOML throws a ParserError naming the file" begin
  p = joinpath(mktempdir(), "bad.toml")
  write(p, "[[assumption]]\nid = \n")
  # The file path (TOML.parsefile) and the bytes path (TOML.Parser, as load_run_data uses it)
  for load in (() -> load_assumptions(p), () -> load_assumptions(p; bytes = read(p)))
    e = try
      load()
    catch err
      err
    end
    @test e isa TOML.ParserError
    @test occursin(p, sprint(showerror, e))
  end
end

@testset "read_years refuses a bad layout" begin
  mktempdir() do d
    p = joinpath(d, "y.csv")
    for text in ("", "\n\n")
      write(p, text); @test refusal(() -> read_years(p)) == "$p is empty"
    end
    for text in ("yr,a_gross,a_net\n1,5,4\n", "year,a_gross\n1,5\n", "year\n1\n")
      write(p, text)
      @test refusal(() -> read_years(p)) == "$p: line 1: header must be year followed by <class>_gross, <class>_net pairs"
    end
    write(p, "\n  \nyr,a_gross,a_net\n1,5,4\n")
    @test refusal(() -> read_years(p)) == "$p: line 3: header must be year followed by <class>_gross, <class>_net pairs"
    write(p, "year,a_gross,a_nett\n1,5,4\n")
    @test refusal(() -> read_years(p)) == "$p: columns 2 and 3 must end in _gross and _net"
    write(p, "year,a_gross,a_net,b_net,b_gross\n1,5,4,3,3\n")
    @test refusal(() -> read_years(p)) == "$p: columns 4 and 5 must end in _gross and _net"
    write(p, "year,a_gross,b_net\n1,5,4\n")
    @test refusal(() -> read_years(p)) == "$p: columns 2 and 3 must name the same class"
    write(p, "year,a_gross,a_net\n1,5,4\n2,5\n")
    @test refusal(() -> read_years(p)) == "$p: line 3 has 2 fields, expected 3"
    write(p, "year,a_gross,a_net\n1,5,4,3\n")
    @test refusal(() -> read_years(p)) == "$p: line 2 has 4 fields, expected 3"
    # A header with no rows is accepted: a table of no years, as years = 0 gives
    write(p, "year,a_gross,a_net\n")
    y = read_years(p)
    @test y.classes == ["a"] && size(y.gross) == (0, 1) && size(y.net) == (0, 1)
  end
end

@testset "value_at_risk, tail_value_at_risk and allocated_capital refuse bad input" begin
  for p in (0, 1, -0.5, 1.5)
    @test refusal(() -> value_at_risk([1.0, 2.0], p)) == "p must lie strictly between 0 and 1, got $p"
  end
  @test refusal(() -> value_at_risk(Float64[], 0.5)) == "need at least one value"
  @test refusal(() -> tail_value_at_risk(Float64[], 0.5)) == "need at least one value"
  for premiums in ([1.0], [1.0, 2.0, 3.0])
    @test refusal(() -> allocated_capital(ones(4, 2), premiums, 0.5)) == "need one premium per class"
  end
end

@testset "premium count, measure and link_order length refusals" begin
  @test refusal(() -> allocated_var_capital(ones(4, 2), [1.0], 0.5)) == "need one premium per class"
  @test refusal(() -> required_capital([1.0, 2.0], 0, 0.5; measure = :foo)) == "measure must be :tvar or :var, got :foo"
  for (x2, s) in (([1.0, 2.0, 3.0], ones(2, 2)), ([1.0, 2.0], ones(3, 2)))
    @test refusal(() -> CapitalModel.link_order([1.0, 2.0], x2, s)) ==
          "link_order needs equal lengths, got 2, $(length(x2)) and $(size(s, 1))"
  end
end

@testset "read_triangle and read_rates refuse a bad layout" begin
  mktempdir() do d
    p = joinpath(d, "t.csv")
    for text in ("", "# a comment\n\n")
      write(p, text); @test refusal(() -> read_triangle(p)) == "$p is empty"
    end
    write(p, "year,paid_1,paid_2\n2000,1,2\n2001,1,\n")
    @test refusal(() -> read_triangle(p)) == "$p: line 1: the header must start with origin_year"
    write(p, "# a comment\n\nyear,paid_1,paid_2\n2000,1,2\n2001,1,\n")
    @test refusal(() -> read_triangle(p)) == "$p: line 3: the header must start with origin_year"
    # Columns are read by position, so column k + 1 must be named paid_k
    write(p, "origin_year,incurred_1,incurred_2\n2000,1,2\n2001,1,\n")
    @test refusal(() -> read_triangle(p)) == "$p: line 1: column 2 of the header must be paid_1, got \"incurred_1\""
    write(p, "# a comment\n\norigin_year,paid_2,paid_1\n2000,1,2\n2001,1,\n")
    @test refusal(() -> read_triangle(p)) == "$p: line 3: column 2 of the header must be paid_1, got \"paid_2\""
    for text in ("", "# a comment\n")
      write(p, text); @test refusal(() -> rates(p)) == "$p: the header must be calendar_year,rate"
    end
    for (text, ln) in ("year,rate\n2000,0.1\n" => 1, "calendar_year,rate,note\n2000,0.1,x\n" => 1,
                       "# a comment\n\nyear,rate\n2000,0.1\n" => 3)
      write(p, text); @test refusal(() -> rates(p)) == "$p: line $ln: the header must be calendar_year,rate"
    end
    write(p, "calendar_year,rate\n2000,0.1,5\n")
    @test refusal(() -> rates(p)) == "$p: line 2 has 3 fields, expected 2"
    for text in ("calendar_year,rate\n", "# a comment\n\ncalendar_year,rate\n\n")
      write(p, text); @test refusal(() -> rates(p)) == "$p: there are no rates below the header"
    end
  end
end

@testset "a triangle needs two origin years, and the bootstrap needs scatter" begin
  @test refusal(() -> Triangle(fill(1.0, 1, 1))) == "a triangle needs at least two origin years, got 1"
  # Every development factor exactly 2: no residual to resample
  flat = Triangle(tri([[1, 2, 4, 8], [3, 6, 12], [5, 10], [7]]))
  @test refusal(() -> simulate_reserve(flat; years = 3, seed = 1, name = "x")) == "the triangle has no scatter to resample"
  @test refusal(() -> simulate_ultimate(flat; years = 3, seed = 1, name = "x")) == "the triangle has no scatter to resample"
end


@testset "a triangle with some columns without scatter bootstraps to finite reserves" begin
  # Columns 1 and 3 have every individual factor equal (1.5 and 2); column 2 has 1.2, 1.3 and 1.1
  t = Triangle(tri([[100, 150, 180, 360, 396], [120, 180, 234, 468], [100, 150, 165], [110, 165], [80]]))
  s2 = CapitalModel.bootstrap_setup(t).s2
  @test s2[1] == 0 && s2[3] == 0 && s2[2] > 0
  @test all(isfinite, simulate_reserve(t; years = 200, seed = 1, name = "x"))
  @test all(isfinite, simulate_ultimate(t; years = 200, seed = 1, name = "x"))
end

@testset "gamma_draw returns 0 for a negative mean and the mean for zero variance" begin
  rng = Xoshiro(1)
  @test CapitalModel.gamma_draw(rng, -1.0, 2.0) == 0.0
  @test CapitalModel.gamma_draw(rng, 3.0, 0.0) == 3.0
end
@testset "negative sizes are refused" begin
  a = data_assumptions()
  tl = load_reserves(a).liability
  M = CapitalModel
  @test refusal(() -> M.yield_changes(a, nothing; years = -1, seed = 1)) == "years must be at least 0, got -1"
  for k in (0, -1)
    msg = "ntasks must be at least 1, got $k"
    @test refusal(() -> M.yield_changes(a, nothing; years = 3, seed = 1, ntasks = k)) == msg
    @test refusal(() -> M.default_losses(a, [1.0], [1.0]; seed = 1, ntasks = k)) == msg
    @test refusal(() -> M.operational_losses(a, [1.0]; seed = 1, ntasks = k)) == msg
    @test refusal(() -> simulate_losses(a; years = 3, seed = 1, ntasks = k)) == msg
    @test refusal(() -> inflation_factors(a; years = 3, seed = 1, ntasks = k)) == msg
    @test refusal(() -> simulate_reserve(tl; years = 3, seed = 1, name = "x", ntasks = k)) == msg
    @test refusal(() -> simulate_ultimate(tl; years = 3, seed = 1, name = "x", ntasks = k)) == msg
  end
  @test refusal(() -> link_scores(Independent(), -1; seed = 1)) == "n must be at least 0, got -1"
  @test refusal(() -> M.fixed(1.5, -1)) == "digits must be at least 0"
end

@testset "link_years takes equal years in row order" begin
  # Of two equal losses, the one in the earlier row counts as the smaller.
  # Equal property losses in rows 1 and 2: ranks 1, 2, 3 by row.
  a = Years(["a", "b"], [1.0 10; 1 20; 2 30], [1.0 10; 1 20; 2 30])
  @test link_years(a, Comonotone(); seed = 1).gross[:, 2] == [10, 20, 30]
  @test link_years(a, Countermonotone(); seed = 1).gross[:, 2] == [30, 20, 10]
  # Equal liability gross losses in rows 1 and 2, told apart by their net
  b = Years(["a", "b"], [1.0 5; 2 5; 3 7], [1.0 1; 2 2; 3 3])
  @test link_years(b, Comonotone(); seed = 1).net[:, 2] == [1, 2, 3]
  @test link_years(b, Countermonotone(); seed = 1).net[:, 2] == [3, 2, 1]
end

@testset "mack and Merz-Wuthrich errors refuse three origin years with a message; four years match by hand, the oldest with a tail too" begin
  t3 = Triangle(tri([[100, 200, 300], [100, 220], [100]]))
  @test refusal(() -> mack_errors(t3)) == "the error formulas need at least four origin years, got 3"
  @test refusal(() -> merz_wuthrich_errors(t3)) == "the error formulas need at least four origin years, got 3"
  # Worked by hand: f = (600/300, 652/420, 330/300) = (2, 163/105, 11/10);
  # sigma^2_1 = (100(2 - 2)^2 + 100(2.2 - 2)^2 + 100(1.8 - 2)^2) / 2 = 4,
  # sigma^2_2 = 200(1.5 - 163/105)^2 + 220(1.6 - 163/105)^2 = 22/21,
  # sigma^2_3 = min((22/21)^2 / 4, 4, 22/21) = 121/441.
  t4 = Triangle(tri([[100, 200, 300, 330], [100, 220, 352], [100, 180], [100]]))
  f, s, s2 = CapitalModel.mack_parameters(t4)
  @test f ≈ [2, 163 / 105, 11 / 10] rtol = 1e-12
  @test s == [300, 420, 300]
  @test s2 ≈ [4, 22 / 21, 121 / 441] rtol = 1e-12
  m = mack_errors(t4)
  @test m.by_year[1] == 0
  @test m.by_year ≈ sqrt.([0, 6942496 / 33075, 85362596 / 180075, 30671293444 / 14586075]) rtol = 1e-10
  @test m.total ≈ sqrt(51671750944 / 14586075) rtol = 1e-10
  w = merz_wuthrich_errors(t4)
  @test w.by_year ≈ sqrt.([0, 6942496 / 33075, 65639596 / 180075, 23906498044 / 14586075]) rtol = 1e-10
  @test w.total ≈ sqrt(42244350544 / 14586075) rtol = 1e-10
  # With a tail T the oldest year's error is that of its tail payment alone: the
  # ultimate 330 T squared, times q / C = (sigma^2_3 / T^2) / 330, so 330 sigma^2_3.
  tailed = Triangle(t4.paid; tail = 1.25)
  @test mack_errors(tailed).by_year[1] ≈ sqrt(330 * 121 / 441) rtol = 1e-10
  @test merz_wuthrich_errors(tailed).by_year[1] ≈ sqrt(330 * 121 / 441) rtol = 1e-10
end

# ---------------------------------------------------------------------------
# The steps of load_assumptions (#75), each on values in memory
# ---------------------------------------------------------------------------

@testset "each assumption id has its own rule" begin
  M = CapitalModel
  # The ids and their order, as before the rules were tabled
  @test M.ASSUMPTION_IDS == [
    "own_funds", "premium.property.gross", "premium.liability.gross",
    "reinsurance.property.retention", "reinsurance.property.limit", "reinsurance.property.premium",
    "loss.property.attritional.mean", "loss.property.attritional.cv",
    "loss.property.large.frequency", "loss.property.large.severity_mean", "loss.property.large.severity_cv",
    "loss.property.catastrophe.frequency", "loss.property.catastrophe.severity_mean",
    "loss.property.catastrophe.severity_cv",
    "loss.liability.attritional.mean", "loss.liability.attritional.cv",
    "loss.liability.large.frequency", "loss.liability.large.severity_mean", "loss.liability.large.severity_cv",
    "link.type", "link.rho", "link.degrees_of_freedom", "economy.inflation.cv",
    "reserve.liability.tail_factor", "link.reserve_property.rho", "link.reserve_liability.rho",
    "economy.expected_inflation", "economy.yield", "economy.inflation.carry_over",
    "market.assets", "market.duration", "market.yield_per_inflation", "market.yield_sd",
    "credit.default_probability", "credit.default_probability_stressed", "credit.loss_given_default",
    "operational.frequency", "operational.typical_cost", "operational.severe_cost",
    "operational.catastrophe_multiplier", "plan.property.loss_ratio", "plan.liability.loss_ratio"]
  @test allunique(M.ASSUMPTION_IDS)
  @test all(id -> haskey(M.RULE_OF_ID, id), M.ASSUMPTION_IDS) && length(M.RULE_OF_ID) == 42
  # Which rule each id has: these ten, and AT_LEAST_0 for every other id
  not_at_least_0 = Dict(
    "link.type" => M.ONE_OF_LINK_TYPES,
    "link.rho" => M.MINUS_1_TO_1, "link.reserve_property.rho" => M.MINUS_1_TO_1,
    "link.reserve_liability.rho" => M.MINUS_1_TO_1,
    "link.degrees_of_freedom" => M.AT_LEAST_0_1,
    "reserve.liability.tail_factor" => M.AT_LEAST_1,
    "economy.inflation.carry_over" => M.ZERO_TO_1,
    "credit.default_probability" => M.ZERO_TO_1, "credit.default_probability_stressed" => M.ZERO_TO_1,
    "credit.loss_given_default" => M.ZERO_TO_1)
  @test length(not_at_least_0) == 10 && issubset(keys(not_at_least_0), M.ASSUMPTION_IDS)
  for id in M.ASSUMPTION_IDS
    @test (id => M.RULE_OF_ID[id]) == (id => get(not_at_least_0, id, M.AT_LEAST_0))
  end
end

@testset "real_within accepts reals inside bounds; rejects those outside, Bool, text, NaN, and Inf if finite" begin
  rw = CapitalModel.real_within
  @test rw(0, 0, 1) && rw(1, 0, 1) && rw(0.5, 0, 1) && rw(-1, -1, 1)
  @test !rw(-0.1, 0, 1) && !rw(1.1, 0, 1)
  @test !rw(true, 0, 1) && !rw(false, 0, 1)          # a Bool is not a number here
  @test !rw("0.5", 0, 1) && !rw(nothing, 0, 1) && !rw(Any[], 0, 1)
  @test !rw(NaN, 0, 1) && !rw(NaN, -Inf, Inf)
  @test rw(Inf, 0, Inf) && !rw(Inf, 0, Inf; finite = true)
  @test rw(1e300, 0, Inf; finite = true) && !rw(-Inf, -Inf, 0; finite = true)
  @test rw(0.1, 0.1, Inf; finite = true) && !rw(0.09, 0.1, Inf; finite = true)
end

@testset "assumption_list returns the given list, allows an empty one, refuses a missing or non-array one" begin
  al(d) = CapitalModel.assumption_list(d, "f.toml")
  l = Any[Dict("id" => "own_funds")]
  @test al(Dict("assumption" => l)) === l
  @test al(Dict("assumption" => Any[])) == Any[]
  for d in (Dict("x" => 1), Dict("assumption" => 1), Dict("assumption" => Dict("id" => "own_funds")))
    @test refusal(() -> al(d)) == "f.toml: no [[assumption]] tables"
  end
end

@testset "check_entry returns the id of a good entry; missing, mistyped, repeated, unknown fields are refused" begin
  list = TOML.parsefile(ASSUMPTIONS_FILE)["assumption"]
  good = list[1]                                     # own_funds
  plan = entry(list, "plan.property.loss_ratio")
  ce(e, taken = String[]) = CapitalModel.check_entry(e, 4, taken, "f.toml")
  with_field(e, f, v) = merge(e, Dict(f => v))
  without(e, f) = (local c = copy(e); delete!(c, f); c)
  @test ce(good) == "own_funds"
  @test ce(plan) == "plan.property.loss_ratio"
  @test ce(with_field(good, "value", "anything")) == "own_funds"     # the value is not checked here
  @test ce(good, ["link.rho"]) == "own_funds"
  @test refusal(() -> ce(1)) == "f.toml: assumption 4 is not a table"
  for f in ("id", "value", "unit", "owner", "reason", "alternatives", "disproof", "invented")
    @test refusal(() -> ce(without(good, f))) == "f.toml: assumption 4 lacks the field $f"
  end
  @test refusal(() -> ce(with_field(good, "id", 7))) == "f.toml: assumption 4 has an id that is not text"
  @test refusal(() -> ce(good, ["own_funds"])) == "f.toml: id own_funds is repeated"
  @test refusal(() -> ce(with_field(good, "id", "own_fund"))) == "f.toml: unknown id own_fund"
  for f in ("unit", "owner", "reason", "disproof")
    @test refusal(() -> ce(with_field(good, f, 7))) == "f.toml: own_funds: $f must be text"
  end
  @test refusal(() -> ce(with_field(good, "alternatives", "none"))) == "f.toml: own_funds: alternatives must be an array"
  @test refusal(() -> ce(with_field(good, "invented", "yes"))) == "f.toml: own_funds: invented must be true or false"
  @test refusal(() -> ce(without(plan, "gap_reason"))) == "f.toml: plan.property.loss_ratio: a plan loss ratio needs a gap_reason"
  @test refusal(() -> ce(with_field(plan, "gap_reason", 7))) == "f.toml: plan.property.loss_ratio: a plan loss ratio needs a gap_reason"
  # Several faults: the first in the order of the checks is reported
  @test refusal(() -> ce(with_field(without(good, "owner"), "id", 7))) == "f.toml: assumption 4 lacks the field owner"
  @test refusal(() -> ce(with_field(with_field(good, "unit", 1), "invented", "no"), ["own_funds"])) == "f.toml: id own_funds is repeated"
  @test refusal(() -> ce(with_field(with_field(good, "unit", 1), "invented", "no"))) == "f.toml: own_funds: unit must be text"
end

@testset "check_value accepts valid values of each id and refuses out-of-range or mistyped ones with its rule" begin
  cv(id, v) = CapitalModel.check_value(id, v, "f.toml")
  ok(id, v) = cv(id, v) === nothing
  a = data_assumptions()
  # Every id accepts its value in the data file
  @test all(id -> ok(id, a[id]), CapitalModel.ASSUMPTION_IDS)
  for id in ("own_funds", "economy.yield", "plan.liability.loss_ratio")
    @test ok(id, 0) && ok(id, 1e6)
    for v in (-1, -0.5, true, Inf, NaN, "1")
      @test refusal(() -> cv(id, v)) == "f.toml: $id: value must be a number of at least 0, got $v"
    end
  end
  for id in ("link.rho", "link.reserve_property.rho", "link.reserve_liability.rho")
    @test ok(id, -1) && ok(id, 1) && ok(id, 0.25)
    for v in (-1.5, 1.5, true, NaN, "0")
      @test refusal(() -> cv(id, v)) == "f.toml: $id must be a number between -1 and 1, got $v"
    end
  end
  for id in ("credit.default_probability", "credit.default_probability_stressed",
             "credit.loss_given_default", "economy.inflation.carry_over")
    @test ok(id, 0) && ok(id, 1) && ok(id, 0.5)
    for v in (-0.1, 1.1, false, NaN, "0.5")
      @test refusal(() -> cv(id, v)) == "f.toml: $id must be a number between 0 and 1, got $v"
    end
  end
  @test ok("reserve.liability.tail_factor", 1) && ok("reserve.liability.tail_factor", 1.5)
  for v in (0.99, Inf, true, "1.01")
    @test refusal(() -> cv("reserve.liability.tail_factor", v)) ==
          "f.toml: reserve.liability.tail_factor must be a finite number of at least 1, got $v"
  end
  @test ok("link.degrees_of_freedom", 0.1) && ok("link.degrees_of_freedom", 5)
  for v in (0, 0.09, Inf, true)
    @test refusal(() -> cv("link.degrees_of_freedom", v)) ==
          "f.toml: link.degrees_of_freedom must be a finite number of at least 0.1, got $v"
  end
  for v in ("independent", "gaussian", "t", "comonotone", "countermonotone")
    @test ok("link.type", v)
  end
  for v in ("clayton", "T", 1, true)
    @test refusal(() -> cv("link.type", v)) ==
          "f.toml: link.type must be one of independent, gaussian, t, comonotone, countermonotone, got $v"
  end
end

@testset "check_complete accepts any order and extras; refuses a missing id, naming the first in order" begin
  ids = CapitalModel.ASSUMPTION_IDS
  cc(found) = CapitalModel.check_complete(found, "f.toml")
  @test cc(ids) === nothing
  @test cc(Set(reverse(ids))) === nothing
  @test cc([ids; "extra"]) === nothing
  @test refusal(() -> cc(ids[2:end])) == "f.toml: id own_funds is missing"
  # The first missing id in the order of ASSUMPTION_IDS is named
  @test refusal(() -> cc(filter(!in(("market.assets", "link.rho")), ids))) == "f.toml: id link.rho is missing"
  @test refusal(() -> cc(String[])) == "f.toml: id own_funds is missing"
end

@testset "read_years refuses NaN, Inf and -Inf cells naming file, line and column, and a repeated class naming the file" begin
  mktempdir() do d
    p = joinpath(d, "y.csv")
    for v in ("NaN", "Inf", "-Inf")
      write(p, "year,a_gross,a_net\n1,5,4\n2,$v,4\n")
      @test refusal(() -> read_years(p)) == "$p: line 3, column 2 (a_gross): \"$v\" is not a finite number"
      write(p, "year,a_gross,a_net\n1,5,4\n2,5,$v\n")
      @test refusal(() -> read_years(p)) == "$p: line 3, column 3 (a_net): \"$v\" is not a finite number"
    end
    write(p, "year,a_gross,a_net,b_gross,b_net,a_gross,a_net\n1,5,4,3,3,2,2\n")
    @test refusal(() -> read_years(p)) == "$p: class names must differ, got a, b, a"
  end
end

@testset "read_years reads negative losses as they are (market_reserves is negative when yields rise)" begin
  mktempdir() do d
    p = joinpath(d, "y.csv")
    write(p, "year,a_gross,a_net,market_reserves_gross,market_reserves_net\n1,-5,-4,-2.5,-2.5\n")
    r = read_years(p)
    @test r.classes == ["a", "market_reserves"]
    @test r.gross == [-5.0 -2.5]
    @test r.net == [-4.0 -2.5]
  end
end

@testset "load_assumptions needs gross premiums above 0 and reinsurance no greater than property's gross" begin
  p, m = said(set("premium.property.gross", 0))
  @test m == "$p: premium.property.gross must be above 0, got 0.0"
  p, m = said(e -> (set("premium.property.gross", 0)(e); set("reinsurance.property.premium", 0)(e)))
  @test m == "$p: premium.property.gross must be above 0, got 0.0"
  p, m = said(set("premium.liability.gross", 0))
  @test m == "$p: premium.liability.gross must be above 0, got 0.0"
  p, m = said(set("reinsurance.property.premium", 60))
  @test m == "$p: reinsurance.property.premium (60.0) must not be above premium.property.gross (55.4)"
  # Equal is allowed: the net property premium is then 0
  a = load_assumptions(changed(set("reinsurance.property.premium", 55.4)))
  @test a["reinsurance.property.premium"] == a["premium.property.gross"]
  @test CapitalModel.net_premiums(a)[1] == 0
end

@testset "net_premiums and loss_ratios refuse impossible premiums changed in memory" begin
  a = data_assumptions()
  G, L, R = "premium.property.gross", "premium.liability.gross", "reinsurance.property.premium"
  np(b; cover = true) = refusal(() -> CapitalModel.net_premiums(b; cover = cover))
  @test np(with(a, R => 60.0)) ==
        "net_premiums: the property net premium must be a finite number of at least 0, got $(55.4 - 60.0)"
  @test np(with(a, G => -1.0); cover = false) ==
        "net_premiums: the property net premium must be a finite number of at least 0, got -1.0"
  @test np(with(a, G => Inf)) ==
        "net_premiums: the property net premium must be a finite number of at least 0, got Inf"
  @test np(with(a, R => NaN)) ==
        "net_premiums: the property net premium must be a finite number of at least 0, got NaN"
  @test np(with(a, L => -1.0)) ==
        "net_premiums: the liability net premium must be a finite number of at least 0, got -1.0"
  @test np(with(a, L => Inf); cover = false) ==
        "net_premiums: the liability net premium must be a finite number of at least 0, got Inf"
  # A net premium of exactly 0 is allowed, as load_assumptions allows it
  @test CapitalModel.net_premiums(with(a, R => 55.4)) == [0.0, 40.0]
  for (id, v) in ((G, 0.0), (G, -1.0), (G, NaN), (L, Inf), (L, 0.0))
    @test refusal(() -> loss_ratios(with(a, id => v))) ==
          "loss_ratios: $id must be a finite number above 0, got $v"
  end
  # Valid assumptions give exactly what the unchanged arithmetic gives
  @test CapitalModel.net_premiums(a) == [a[G] - a[R], a[L]]
  @test CapitalModel.net_premiums(a; cover = false) == [a[G], a[L]]
  @test loss_ratios(a).model == CapitalModel.expected_gross_losses(a) ./ [a[G], a[L]]
end

@testset "load_assumptions reports the first fault" begin
  # A bad value in one entry comes before a missing field in the next
  p, m = said(e -> (e[3]["value"] = -7; delete!(e[4], "owner")))
  @test m == "$p: premium.liability.gross: value must be a number of at least 0, got -7"
  # Within an entry, its fields come before its value
  p, m = said(e -> (e[3]["unit"] = 1; e[3]["value"] = true))
  @test m == "$p: premium.liability.gross: unit must be text"
  # A fault in an entry comes before a missing id
  p, m = said(e -> (deleteat!(e, 1); entry(e, "loss.property.attritional.mean")["value"] = -7))
  @test m == "$p: loss.property.attritional.mean: value must be a number of at least 0, got -7"
  # Missing ids come before the operational costs
  p, m = said(e -> (deleteat!(e, 1); entry(e, "operational.typical_cost")["value"] = 0))
  @test m == "$p: id own_funds is missing"
end

# ---------------------------------------------------------------------------
# One place splits a run into tasks (#76)
# ---------------------------------------------------------------------------

@testset "in_tasks gives every row to exactly one contiguous range for any n and k; ntasks below 1 refused" begin
  for (n, k) in ((0, 1), (0, 3), (1, 4), (10, 1), (10, 3), (10, 10), (3, 7), (1000, 4))
    hits = zeros(Int, n)
    got = UnitRange{Int}[]
    lk = ReentrantLock()
    CapitalModel.in_tasks(n, k) do rows
      lock(() -> push!(got, rows), lk)
      for i in rows
        hits[i] += 1
      end
    end
    @test all(==(1), hits)                               # every row once
    @test sort(got; by = r -> (first(r), last(r))) == [(div(n * (j - 1), k) + 1):div(n * j, k) for j in 1:k]
  end
  for k in (0, -1)
    @test refusal(() -> CapitalModel.in_tasks(rows -> nothing, 5, k)) == "ntasks must be at least 1, got $k"
  end
end

@testset "the simulate functions split the same way" begin
  a = data_assumptions()
  tl = load_reserves(a).liability
  M = CapitalModel
  function draws(k)
    l = simulate_losses(a; years = 50, seed = 3, ntasks = k)
    f = inflation_factors(a; years = 50, seed = 3, ntasks = k)
    c = l.catastrophe[:, 1]
    (l.attritional, l.large, l.catastrophe, f,
     M.yield_changes(a, f; years = 50, seed = 3, ntasks = k),
     M.default_losses(a, c, c; seed = 3, ntasks = k),
     M.operational_losses(a, c; seed = 3, ntasks = k),
     simulate_reserve(tl; years = 50, seed = 3, name = "liability", ntasks = k),
     simulate_ultimate(tl; years = 50, seed = 3, name = "liability", ntasks = k))
  end
  x = draws(1)
  for k in (2, 7, 64)
    @test draws(k) == x
  end
end

# ---------------------------------------------------------------------------
# The confidence level, the discount multiplier and the carry-over, once each (#77)
# ---------------------------------------------------------------------------

@testset "CONFIDENCE is 0.995 and summary uses it; discount multiplier and carry-over steps match hand values" begin
  M = CapitalModel
  @test M.CONFIDENCE === 0.995
  a = data_assumptions()
  yr = run_model(a; years = 400, seed = 2, without = copy(M.RISKS))
  total = vec(sum(yr.net; dims = 2))
  s = Dict(M.capital_summary(a, yr))
  @test s["var995"] == value_at_risk(total, M.CONFIDENCE)
  @test s["tvar995"] == tail_value_at_risk(total, M.CONFIDENCE)
  # The discount multiplier: (1 + expected inflation) / (1 + yield)
  b = with(a, "economy.expected_inflation" => 0.03, "economy.yield" => 0.05)
  @test M.discount_multiplier(b) == 1.03 / 1.05
  @test M.discount_multiplier(b, 0.07) == 1.03 / 1.07
  @test M.moved_multiplier(b, 2.0) == M.discount_multiplier(b, 0.05 + 2.0 / 100)
  # The carry-over step: year t's factor is (1 + s)(1 + s c)...(1 + s c^(t - 1))
  @test M.carried(1.0, 0.1, 0.5, 1) == 1.1
  @test M.carried(1.1, 0.1, 0.5, 2) == 1.1 * 1.05
  @test M.carried(2.0, 0.1, 0.5, 3) == 2.0 * 1.025
  @test M.carried(1.0, 0.1, 0.0, 2) == 1.0
  # Old claims and new business take the same factors
  w = [0.5, 0.3, 0.2]
  m1 = M.carried(1.0, 0.1, 0.5, 1); m2 = M.carried(m1, 0.1, 0.5, 2); m3 = M.carried(m2, 0.1, 0.5, 3)
  @test M.new_business_excess(w, 0.1, 0.5) ≈ 0.5 * (m1 - 1) + 0.3 * (m2 - 1) + 0.2 * (m3 - 1)
  @test M.discounted_value(w, 0.1, 1.0, 0.5) ≈ 0.5 * m1 + 0.3 * m2 + 0.2 * m3
end

@testset "run_model steps: class_column finds a class by name in any order; absent or repeated name refused" begin
  M = CapitalModel
  @test M.class_column(["property", "liability"], "property") == 1
  @test M.class_column(["liability", "property"], "property") == 2
  @test M.class_column(["liability", "property"], "liability") == 1
  @test refusal(() -> M.class_column(["liability", "property"], "reserve")) ==
        "no column named reserve in liability, property"
  @test refusal(() -> M.class_column(["property", "liability", "property"], "property")) ==
        "column property appears 2 times in property, liability, property"
end

@testset "run_model steps: check_property_first accepts property first and refuses any other order" begin
  M = CapitalModel
  @test M.check_property_first(["property", "liability"]) === nothing
  @test M.check_property_first(M.simulate_losses(data_assumptions(); years = 3, seed = 1).classes) === nothing
  @test refusal(() -> M.check_property_first(["liability", "property"])) ==
        "property must be the first class, the one link_years leaves in place, got liability, property"
  @test refusal(() -> M.check_property_first(["liability", "reserve"])) ==
        "no column named property in liability, reserve"
end

@testset "run_model steps: apply_cover! recovers on property by name in any order, lowers net; unknown refused" begin
  M = CapitalModel
  l = Layer(30, 40)
  # Property's storms are 20, 50 and 100: recoveries 0, 20 and 40 (the limit).
  # Liability's column holds 90s, which would recover 40 each if it were taken.
  cats = [90.0 20.0; 90.0 50.0; 90.0 100.0]
  net = [5.0 60.0; 6.0 80.0; 7.0 150.0]
  rec = M.apply_cover!(net, l, ["liability", "property"], cats)
  @test rec == [0.0, 20.0, 40.0]
  @test net == [5.0 60.0; 6.0 60.0; 7.0 110.0]
  # The same figures with property first
  net2 = [60.0 5.0; 80.0 6.0; 150.0 7.0]
  @test M.apply_cover!(net2, l, ["property", "liability"], cats[:, [2, 1]]) == [0.0, 20.0, 40.0]
  @test net2 == [60.0 5.0; 60.0 6.0; 110.0 7.0]
  @test refusal(() -> M.apply_cover!(copy(net), l, ["liability", "x"], cats)) == "no column named property in liability, x"
end

@testset "run_model steps: inflate_new_business! raises gross and net by the carried excess, found by name" begin
  M = CapitalModel
  # Liability first. Property's attritional plus large loss is 1.0 then 1.5.
  ys = Years(["liability", "property"], [10.0 1.0; 20.0 2.0], [10.0 0.5; 20.0 2.0])
  lo = Losses(["liability", "property"], [3.0 0.6; 3.0 1.0], [4.0 0.4; 4.0 0.5], [0.0 9.0; 0.0 9.0])
  # A 10% surprise in year 1 and none in year 2, carried on at half a year.
  # Property pays all in year 1: excess 0.1. Liability pays half in each of
  # two years: 0.5 * 0.1 + 0.5 * (1.1 * 1.05 - 1) = 0.1275.
  @test M.inflate_new_business!(ys, lo, [1.1, 1.0], 0.5, [1.0], [0.5, 0.5]) === ys
  @test ys.gross ≈ [10 * 1.1275 1.0 + 0.1; 20.0 2.0]
  @test ys.net ≈ [10 * 1.1275 0.5 + 0.1; 20.0 2.0]
  @test ys.gross[2, :] == [20.0, 2.0] && ys.net[2, :] == [20.0, 2.0]
  # The same with property first, in the losses and the years alike
  yp = Years(["property", "liability"], [1.0 10.0; 2.0 20.0], [0.5 10.0; 2.0 20.0])
  lp = Losses(["property", "liability"], [0.6 3.0; 1.0 3.0], [0.4 4.0; 0.5 4.0], [9.0 0.0; 9.0 0.0])
  M.inflate_new_business!(yp, lp, [1.1, 1.0], 0.5, [1.0], [0.5, 0.5])
  @test yp.gross ≈ ys.gross[:, [2, 1]] && yp.net ≈ ys.net[:, [2, 1]]
  # Each class is found by name in the losses and in the years separately
  yq = Years(["liability", "property"], [10.0 1.0; 20.0 2.0], [10.0 0.5; 20.0 2.0])
  M.inflate_new_business!(yq, lp, [1.1, 1.0], 0.5, [1.0], [0.5, 0.5])
  @test yq.gross ≈ ys.gross && yq.net ≈ ys.net
end

@testset "run_model steps: add_further_columns appends only the given columns in order; none gives the input" begin
  M = CapitalModel
  ys = Years(["liability", "property"], [1.0 2.0; 3.0 4.0], [1.0 1.5; 3.0 4.0])
  @test M.add_further_columns(ys) === ys
  z = M.add_further_columns(ys; reserve = [10.0 20.0; 30.0 40.0], market_assets = [5.0, 6.0],
                            market_reserves = [-1.0, -2.0], default = [0.5, 0.0],
                            operational = [7.0, 8.0])
  @test z.classes == ["liability", "property", "reserve_property", "reserve_liability",
                      "market_assets", "market_reserves", "default", "operational"]
  @test z.gross == [1.0 2.0 10.0 20.0 5.0 -1.0 0.0 7.0; 3.0 4.0 30.0 40.0 6.0 -2.0 0.0 8.0]
  @test z.net == [1.0 1.5 10.0 20.0 5.0 -1.0 0.5 7.0; 3.0 4.0 30.0 40.0 6.0 -2.0 0.0 8.0]
  # Only the columns given, in their order, after the classes as they were
  d = M.add_further_columns(ys; operational = [7.0, 8.0], default = [0.5, 0.0])
  @test d.classes == ["liability", "property", "default", "operational"]
  @test d.gross == [1.0 2.0 0.0 7.0; 3.0 4.0 0.0 8.0]
  @test d.net == [1.0 1.5 0.5 7.0; 3.0 4.0 0.0 8.0]
end
