# research_insurance_capital_models

Research into the construction and generation of capital models as used in
the general insurance industry: exploring the main modelling options and how
they work.

The work is done in Julia, as a package called `CapitalModel` (`Project.toml`,
with the exact versions pinned in `Manifest.toml`). The code lives in `src/`
and the tests in `test/`.

`src/CapitalModel.jl` declares the module, its exports and imports, and
`in_tasks`, which splits a run's rows over tasks. It includes one file per
part of the model, in this order:

- `src/years.jl`: simulated years of loss and reading data files
- `src/measures.jl`: VaR, TVaR, required capital and its allocation
- `src/reinsurance.jl`: the property catastrophe layer
- `src/random.jl`: seeded random draws used across the model
- `src/links.jl`: links between the classes
- `src/assumptions.jl`: reading and checking `data/assumptions.toml`
- `src/losses.jl`: gross losses by class
- `src/inflation.jl`: shared claims inflation
- `src/Reserving.jl`: reserving methods and reserve risk
- `src/reserves_in_model.jl`: valuing the reserves within a run
- `src/market_risk.jl`, `src/reinsurer_default.jl`, `src/operational_risk.jl`:
  the other risks
- `src/run.jl`: one whole run, `run_model`
- `src/output.jl`: writing and summarising a run
- `src/simulation_error.jl`: the range of the 99.5% figures over seeds
- `src/precompile.jl`: a small run made while the package is precompiled, so
  that later runs do not compile the common paths again

## Status

A first, small model of premium risk on next year's business and reserve risk
on old claims, market risk on the assets, the chance that the reinsurer fails and operational risk, for an invented insurer with two classes of business, property
and liability. Its purpose is to show how required
capital, and its split between the classes, change when only the link between
the classes changes. The background research is in
[docs/capital-models.md](docs/capital-models.md).

## Running

Everything runs in a container. You need [just](https://just.systems/) and
[podman](https://podman.io/). From the repository root:

```sh
just build                 # build the project image
just test                  # run the tests in the image
just run path/to/file.jl   # run a Julia script in the image
```

To use another engine, set `CONTAINER_ENGINE`, for example
`CONTAINER_ENGINE=docker just test`.

Tests use Julia's standard `Test` library and run with `Pkg.test()`.
They need more than one thread, as several of them check that a result is the
same however the work is split into tasks: `just test` runs them on four
(`julia --project=. --threads=4 -e 'using Pkg; Pkg.test()'`), and on one
thread the run warns and fails.
Scripts run with `--threads=auto`, and receive the current commit as
`CODE_VERSION` and the image name as `IMAGE`. Write script output under
`out/`, which git ignores.

`just run` keeps the code it compiles in the volume
`insurance-capital-models-depot`, so only the first run after a change under
`src/` or a rebuilt image compiles the package, which takes some seconds. A
change under `data/` needs no rebuild.

## How the model works

All money is in GBP millions. The section numbers refer to
[docs/capital-models.md](docs/capital-models.md).

**The assumptions file.** Every input lives in `data/assumptions.toml`, one
`[[assumption]]` table per value, never in the code (section 11.3), except the
claims triangles and past claims inflation, which are data files of their own
(see "Reserve risk" below). Each entry
has an `id`, its `value` and `unit`, an `owner`, the `reason` for it, the
`alternatives` considered, what would show it to be wrong (`disproof`) and
whether it is `invented`. Every value here is invented. The plan's loss ratios
sit beside the model's, each with a `gap_reason`, and the simulation never
reads them (section 10.1). `load_assumptions` refuses a file with a missing
field, or a missing, repeated or unknown id.

**Loss simulation and seeding.** `simulate_losses` draws each simulated year's
gross loss by class (sections 6.1, 6.2 and 9.7). The attritional loss is
lognormal, set by its mean and coefficient of variation. Large losses, and
property's catastrophe losses, are a Poisson count of lognormal sizes, added
up. Liability has no catastrophe loss. Every (seed, class, kind of loss,
simulated year) has its own random number generator, built from the SHA-256 of
a text key. The results are therefore the same on one thread or many, and the
gross losses simulated for the first 1,000 years of a longer run equal those of
a 1,000-year run. The link (below) then pairs the classes' years across the
whole run, so the stored years of runs of different lengths differ.

**The reinsurance layer.** Property buys one catastrophe layer: it pays the
part of the year's catastrophe loss above 30, up to 40, and costs 5.4 (sections
4.2 and 6.3). Net premium is gross premium less that cost: 50 for property and
40 for liability. Liability buys no cover, so its net loss is its gross loss.
The reinsurer may fail: see "Reinsurer default" below.

**The link between classes.** The classes' years are simulated separately and
then paired by re-ordering the liability years, never by simulating new ones
(section 7.2). The link can be independent, Gaussian with a correlation `rho`,
t with `rho` and degrees of freedom, comonotone (worst beside worst) or
countermonotone (worst beside best). The assumptions choose a Gaussian link
with `rho` 0.25. Before inflation (below), each class keeps exactly its own
losses, so only the total, and the split of capital between the classes,
change with the link. With inflation on, a liability year that the link moves
takes the factor of its new row.

**Shared inflation.** There is one claims inflation surprise per simulated
year (`inflation_factors`): a lognormal factor with mean 1 and coefficient of
variation `economy.inflation.cv` (0.04, invented; the program in section 9.7 is
the source), the surprise s being the factor less 1. It raises property's
attritional and large losses, and liability's losses, so a year of high
inflation is bad for both classes together. The surprise does not stop at the
year's own prices: as for old claims (see "Reserves in the model" below), it
carries on into each later year in which the year's claims are paid, at
`economy.inflation.carry_over` (0.5) times the year before. Each class's
claims are taken to be paid in the pattern of its own restated triangle (the
chain ladder's factors, and liability's tail), and the share paid in year t of
the claims' life is multiplied by (1 + s)(1 + s/2)(1 + s/4)… to t terms. So a
4% surprise adds about 5.2% to property's attritional and large losses and
6.7% to liability's losses, not 4%; with a carry-over of 0 it would add 4%. No
expected inflation and no discounting are applied to next year's business.
The surprise comes on top of the class spreads and the link, which do not
change. Catastrophe losses are not inflated, so the reinsurance recoveries are
the same with and without it. The classes are paired on their losses before
inflation, and then year i's surprise is applied to both classes in row i; the
other order would give the two classes different years' inflation. Each (seed,
year) has its own generator, so the results are the same on any number of
threads, and a shorter run's factors are the start of a longer run's.
The same surprise also reaches the reserves (see "Reserves in the model"
below). `without = ["inflation"]` (`--without inflation`) switches it off,
and the reserves are then not inflated either;
`--without inflation,reserve,market,default,operational` gives exactly the figures from before inflation
was added.

**Columns.** A run's results (`Years`, and `DIR/years.csv`) have one column per
risk and class, each with a gross and a net loss. The columns are,
in this order, `property`, `liability`, `reserve_property`,
`reserve_liability`, `market_assets`, `market_reserves`, `default` and `operational`, each
present only if its risk is on. Every figure works
on whatever columns are present, in any order. Required capital is on the
total of all columns. The TVaR and VaR splits give each column a share,
printed as `allocated_tvar995_<column>` and `allocated_var995_<column>`. The
shares add up to required capital. Premiums go by column name, not position:
only `property` and `liability` take premium (net 50 and 40), and every other
column's premium is 0, so that column's share is its whole contribution to the
tail.

**VaR.** The 99.5% value at risk is the loss exceeded in one simulated year in
200: the `ceil(n * 0.995)`-th smallest total net loss (section 2.2).

**TVaR and the split.** The 99.5% tail value at risk is the average of the
worst 0.5% of total net losses. Required capital is the VaR or TVaR less the
total net premium of 90. The split by class is co-TVaR: each class's average
net loss in the years that make up the total's tail, less that column's net
premium (see "Columns"; section 4.3). The parts add up to the whole.

**The split of the VaR.** The 99.5% VaR is split by class by spread VaR, as
Lloyd's does (sections 7.4 and 8.4). Rank the years by total net loss, rank 1
being the smallest. Average each class's net loss over a band of ranks on
either side of the VaR, from `ceil(n p - h)` to `ceil(n p + h)` with
`h = 1.96 sqrt(n p (1 - p))` (kept within 1 to `n`): ranks 99,457 to 99,544
for 100,000 years. Then scale the averages so that they add up to the VaR.
Where several years have the same total, a rank holds the average of those
years. The single year at the VaR is an unstable guide to the split (co-VaR,
section 4.3), and averaging over the band steadies it. Less each class's net
premium, the VaR shares add up to required capital on VaR, to rounding in the
printed figures. The functions are `var_band`, `allocate_var` and
`allocated_var_capital`.

**Simulation error.** A figure from simulated years is itself an estimate: a
different seed gives a slightly different VaR or TVaR (section 8.4). So
`scripts/run_model.jl` also prints a 95% range for the 99.5% VaR and TVaR,
from 10 seeds: it repeats the whole run, with the same number of years, link,
cover and `without` list, at seeds `seed` to `seed + 9`. The range is the figure of the run at
`seed`, plus or minus the 97.5% point of the t distribution with 9 degrees of
freedom times the standard deviation of the 10 runs' figures. It is not
divided by the square root of 10, because it describes one run's figure, not
the average of the 10. The range measures simulation error only: it says
nothing about parameter or model uncertainty, which come from the
assumptions and the choice of model, and which more simulated years cannot
reduce.

**Running it.** Through `just`, which runs each script in the project image:

```sh
just run scripts/run_model.jl --years 100000 --seed 2026
just run scripts/run_model.jl --link t:0.25:5 --no-cover --out out/no-cover
just run scripts/run_model.jl --without inflation
just run scripts/run_model.jl --without inflation,reserve
just run scripts/run_model.jl --without market,default,operational
just run scripts/compare_links.jl --table
just run scripts/compare_links.jl --years 100000 --seed 2026
just run scripts/reserve_risk.jl --years 100000 --seed 2026
```

`scripts/run_model.jl` takes `--years N` (default 100000), `--seed S` (default
2026), `--link SPEC` (`independent`, `gaussian:RHO`, `t:RHO:DF`, `comonotone`
or `countermonotone`; default from the assumptions), `--no-cover`,
`--without LIST` (risks to leave out, names separated by commas: `inflation`, `reserve`,
`market`, `default` and `operational`; an unknown name is an error) and `--out DIR` (default `out`; a value that starts with `--` is an error, so write `./--x` for such a name). It writes every simulated year, by column, gross
and net, to `DIR/years.csv`, and to `DIR/run.toml` the years, seed, link,
cover, without, Julia version, code version, image and the SHA-256 of the assumptions
file and of `data/triangle_property.csv`, `data/triangle_liability.csv` and
`data/claims_inflation.csv`, so that the run can be repeated; `DIR` is created and checked to be writable, with any `years.csv` and `run.toml` already in it, before anything is simulated, and the hashes are of the bytes the run read. It prints net premium, the 99.5% VaR
and TVaR, required capital on each, the one co-TVaR allocated capital line and one
spread VaR allocated capital line per column (`allocated_tvar995_<column>`,
`allocated_var995_<column>`), and the plan's and model's loss ratios, then `var995_low`, `var995_high`,
`tvar995_low` and `tvar995_high`, the 95% range of each figure from 10 seeds
(see "Simulation error" above). The range takes ten whole runs, so the script
takes about eleven times as long as a single run.

`scripts/compare_links.jl` prints a CSV table of required capital and its
split under each link. It runs the model with the shared inflation, the reserves, market risk, reinsurer default and operational risk off, so that
only the link changes between its rows, and its figures will therefore not
match those of `scripts/run_model.jl`, which has them all on unless given
`--without inflation,reserve,market,default,operational`. With `--table` it uses the twenty years of section 1.2
at 90% (as given, countermonotone, the average of 20,000 independent pairings,
and comonotone). Otherwise it runs the model once per link (countermonotone,
independent, `gaussian:0.25`, `t:0.25:5` and comonotone) and reports the 90%
and 99.5% TVaR and the 99.5% VaR. The `property` and `liability` columns hold each class's allocated
capital: co-TVaR for the TVaR rows and spread VaR for the `var995` rows. The
standalone columns show each class's own figure, which does not change with the link.

## Reserve risk

The insurer also owes 100 on old claims (section 2.1), and that is an
estimate that can move. `src/Reserving.jl` holds the reserving methods of
section 6.4 and Appendix A.

**The chain ladder and its errors.** A `Triangle` holds cumulative payments by
origin year (rows, oldest first) and development year (columns), with `NaN`
where not yet known, and a tail factor of at least 1 (default 1): the growth
from the last column to ultimate, paid in one lump the year after the last
column. `read_triangle` reads one from a CSV file, skipping lines that start
with `#`. Its header must be `origin_year,paid_1,...,paid_n`:
columns are read by position, so another name or order is refused. Its `origin_year` column must hold consecutive whole years, oldest
first; the latest is kept with the triangle, and an error about the file starts
with its path. `chain_ladder` gives the development factors and each origin year's
reserve (Appendix A.1). `mack_errors` gives Mack's standard error to ultimate
(Appendix A.2) and `merz_wuthrich_errors` the Merz-Wüthrich standard error of
the one-year result (Appendix A.3), by origin year and in total; both need at
least four origin years. The last variance follows Mack's own rule. The tail
payment varies with the last column's variance and has no estimation error:
with q the last variance over the tail squared and C the amount at the last
column, q/C is added to every origin year's process part in Mack's formula,
and in Merz-Wüthrich only to the oldest year, the one whose next step is the
tail. `one_year_result(t, next)` adds a given next diagonal (one cumulative
amount per origin year) to the triangle, refits the factors with the tail
kept, projects again, and gives each origin year's loss: the rise in its
estimated ultimate.

**Checked on published triangles.** `test/fixtures` holds two published
triangles: Merz and Wüthrich (2008), Tables 2 to 4, and Taylor and Ashe (1983)
as printed by England, Verrall and Wüthrich (2019), Tables 1 and 2. The tests
reproduce the published reserve, one-year and ultimate standard errors:
2,237,826, 81,080 and 108,401 for the first, within 1 (each origin year within
2.5, as the paper's inputs are rounded), and 18,680,856, 1,778,968 and
2,447,095 for the second, each origin year within 1. On the 2008 paper's
actual next diagonal the total loss is 40,075. None of this changes a figure
that the model prints.

**Our triangles.** The insurer's reserves of 100 had no claims history behind
them. `data/triangle_property.csv` and `data/triangle_liability.csv` are an
invented claims triangle for each class, of cumulative payments in GBP
millions, and `data/claims_inflation.csv` is the past claims inflation by
calendar year. The two triangles and the past inflation are the assumption:
they are data files, not entries in `data/assumptions.toml`. Property runs off
within its six years and has no tail. Liability has a tail factor of 1.01, a
judgement held as `reserve.liability.tail_factor` (invented; at least 1; the
last factor seen is 1.014). `load_reserves(a)` returns both triangles,
restated, each with its tail.

**Restated to today's prices.** Every past payment is restated to prices at
the valuation date before the chain ladder is fitted. Origin year i after k
years is paid in calendar year c = i + k - 1, and the latest diagonal is
calendar year 10. `restate` refuses a rates table whose last year is not the
triangle's latest origin year, so `claims_inflation.csv` cannot gain a later
year before the triangles do. `load_reserves` names both files in that refusal. Each yearly (not cumulative) payment is multiplied by
(1 + rate in c)^0.5, for the half year of inflation since it was paid on
average, and by (1 + rate) for every later year up to 10. The payments are
then added up again. Restating does not lower the risk: liability's one-year
error is 13.2% of its reserve as paid, and 13.6% restated. It is done
because it is the right order of work, and because it lets future inflation
be set separately.

**By construction, not evidence.** Restated, the reserves are 30.000 for
property and 69.995 for liability. Their one-year standard errors are 3.000
and 9.512, and their errors to ultimate 3.395 and 14.578. Taken as
independent, the two give about 10 over one year and 15 to ultimate, the
figures in section 6.4. That agreement is by construction: the triangles
were drawn from a random generator and scaled to give those figures, so it is
no evidence for them. The model uses them: see "Reserves in the model" below.

**Simulating one year.** The formulas give a standard deviation only, and a
99.5% figure needs a whole distribution. `simulate_reserve(t; years, seed,
name)` simulates the one-year result by re-reserving, the "actuary in the
box" of section 6.4. It bootstraps Mack's model, not the over-dispersed
Poisson model, because only Mack's rests on the assumptions behind the
Merz-Wüthrich formula, so only it can be checked against it (England, Verrall
and Wüthrich, 2019, sections 2.2 and 3.2, and Appendix 1). For each simulated
year it resamples the scaled residuals of the past individual factors, with
Mack's bias adjustment and after subtracting their mean, and refits the
factors. The paper's steps do not say to subtract the mean, but without it
the average result on the Taylor-Ashe data is about 0.3% of the reserve
instead of zero. It then draws next year's cumulative amounts, and the tail
payment, from gamma distributions with Mack's mean and variance. If a
resampled factor is negative, the mean of the next cumulative amount would be
negative too; it is treated as zero, so that amount is 0 and no draw is made.
Last, it adds that new diagonal to the original triangle, not the resampled
one, refits and projects. A row holds next year's payments and then the
re-estimated payments of each later year. Its total less the opening reserve
is that simulated year's one-year loss. `simulate_ultimate` runs the same
simulation to the end and gives each simulated year's total future payments.
Each (seed, class, simulated year) has its own generator, so results are the
same on any number of threads. With 400,000 simulations, on both published
triangles and both of ours, the standard deviations are within 1% of the
Merz-Wüthrich and Mack totals. The Taylor-Ashe one-year 99.5% VaR is within 2%
of the published 4,867,412.

**The tail** has no estimation error, because nothing was estimated: the
liability factor of 1.01 is a judgement, not a fit. Its payment still varies,
with the last column's variance.

**The script.** `scripts/reserve_risk.jl [--years N] [--seed S]` (defaults
100000 and 2026) prints CSV with the header
`class,view,reserve,formula_sd,simulated_sd,simulated_mean,var995`, to three
decimals: `one_year` and then `ultimate`, for `property`, `liability` and
`together`. `together` adds the two classes, taken as independent. The
mean and VaR are of the loss: the simulated outcome less the opening
reserve. With the defaults:

    class,view,reserve,formula_sd,simulated_sd,simulated_mean,var995
    property,one_year,30.000,3.000,2.992,0.002,7.875
    property,ultimate,30.000,3.395,3.393,0.002,8.979
    liability,one_year,69.995,9.512,9.528,0.029,26.035
    liability,ultimate,69.995,14.578,14.602,0.037,41.499
    together,one_year,99.995,9.974,9.996,0.031,27.310
    together,ultimate,99.995,14.968,15.001,0.039,41.869

**Reserves in the model.** `run_model` adds two columns after the classes,
`reserve_property` and `reserve_liability`: the one-year result on each
class's reserves. The loss is the value of (next year's payments + the new
estimate of the rest) less the opening reserve, which is the value of the
expected payments, 30.000 and 69.995. The rows come from `simulate_reserve`,
so without inflation each column's standard deviation is about the
Merz-Wüthrich figure (3.000 and 9.512). Reserves are after reinsurance and
there is no cover on old claims, so gross equals net.

- *The link.* A bad year for a class goes with bad news on its own old claims:
  a Gaussian rank link of 0.5 (`link.reserve_property.rho`,
  `link.reserve_liability.rho`; section 3.2) between each class's reserve
  result and that class's gross loss before inflation, catastrophe included
  for property. That is a rank correlation of about 0.48. Each link has its
  own random scores, and a row of payments moves as a whole.
- *Inflation.* It reaches old claims. Expected inflation is 3% a year
  (`economy.expected_inflation`). The year's surprise s hits every payment, and
  half of it (`economy.inflation.carry_over`) carries on into each later year:
  year t's payments are multiplied by (1 + s)(1 + s/2)(1 + s/4)… to t terms.
  On the expected payments a 4% surprise adds 1.43 (property) and 4.27
  (liability), or 1.20 and 2.80 with no carry-over.
- *Discounting.* Reserves are discounted at a yield of 3% (`economy.yield`),
  payments falling mid-year. The yield equals expected inflation, so the
  opening value stays the sum of the payments at today's prices.
  `value_payments(a, payments; surprise = 0.0, yield_change = 0.0)` is this
  valuation, exported; `yield_change` moves the yield (see "Market risk").
- *Order of work:* link, then inflate, then value.
- Results are in start-of-year money: neither the expected return on assets
  nor the unwinding of the discount is counted.
- The capital figures take new business to its final cost, but old reserves
  over one year only, the one-year view of section 6.4.
- `--without reserve` (`without = ["reserve"]`) removes both columns,
  and `market_reserves` with them, and leaves the other columns unchanged.

With the defaults (100,000 years, seed 2026) and market risk, reinsurer default and operational risk off
(`--without market,default,operational`), the reserves raise VaR from 174.3
to 191.6 and TVaR from 205.7 to 223.6, so required capital goes from 84.3 to
101.6 on VaR and from 115.7 to 133.6 on TVaR. The own funds of 60
(`own_funds`) are now well below required capital on both measures. The TVaR
split is 54.9 property, 58.3 liability, 4.1 `reserve_property` and 16.3
`reserve_liability`.

## Market risk

The insurer's 160 of assets (`market.assets`) are all bonds that lose 3% of
their value per point rise in yields (`market.duration`). There are no shares
or other assets. Assets less the opening reserves of 30.000 and 69.995 are the
own funds of 60.

The yield moves once per simulated year (`yield_changes`): half a point per 1%
of inflation surprise (`market.yield_per_inflation`), plus an unrelated normal
movement with a standard deviation of 0.5 points (`market.yield_sd`, invented).
Without inflation, only the unrelated part moves it. Each year's movement has
its own generator, so the other columns and the number of threads do not change
it.

- `market_assets` is the bonds' loss (`bond_loss`): 160 × 3% per point.
- `market_reserves` is the change in the value of both classes' reserves (the
  same linked rows as the reserve columns, at the year's surprise) when the
  yield moves. Higher yields discount the payments more, so it is negative when
  yields rise.
- Both are losses: a fall in the bonds is positive, and a fall in the value of
  the reserves is negative. Gross equals net. The two effects are kept in
  separate columns so that a reader sees which one is doing the work (section
  6.5).
- *Timing.* The new yield applies from the end of the year. Next year's
  payments are unaffected, and year t's are discounted at it for t − 1.5 years.
  `value_payments(a, payments; surprise, yield_change)` takes the change in
  points (2.0 is two points).
- *Section 6.5's example.* 4% surprise inflation moves yields up 2 points, and
  the bonds lose 9.6. Section 6.5 leaves out the offset on the reserves, which
  this model adds: on the expected payments the reserves gain 0.17 (property)
  and 2.04 (liability). With yields up 1 point and no inflation, the reserves
  gain 1.05 in all. These three figures come from the model, not from section
  6.5.
- The expected return is not counted: the columns are movements away from
  expectation.
- `--without market` removes both columns and leaves the other columns
  unchanged. `--without reserve` also removes `market_reserves`.

With the defaults (100,000 years, seed 2026), `market_assets` has a standard
deviation of 9.86 and a 99.5% VaR of 26.5; `market_reserves` has a standard
deviation of 2.23; the two are strongly negatively correlated.

## Reinsurer default

There is one reinsurer. It fails in 1% of years (`credit.default_probability`),
or in 5% of years (`credit.default_probability_stressed`) in which the year's
catastrophe loss is 70 or more, the point at which the cover is exhausted
(retention 30 plus limit 40; section 6.6). In a year in which it fails, half of
that year's recovery is lost (`credit.loss_given_default`): recoveries of 40
and 28 cost 20 and 14. Without a failure the loss is 0.

- Only this year's recovery is exposed. Recoveries on past storms are taken as
  collected.
- The `default` column's gross loss is 0 and its net loss is the part of the
  recovery never collected (`default_losses`).
- The failure has its own random stream, one generator per (seed, simulated
  year). It does not depend on the link or on inflation, and the results are
  the same on any number of threads.
- With `--no-cover` there is no recovery, so the column is zero.
  `--without default` removes it and leaves the other columns unchanged.

A loss this rare hardly shows at 1 in 200 on its own. With the defaults
(100,000 years, seed 2026) the reinsurer failed with a recovery at stake in
only 0.16% of years, fewer than 1 in 200, so the column's own 99.5% VaR is 0.
Its mean is 0.02 and its largest loss 20. It still takes a share of capital,
because its losses fall in catastrophe years, which are the years that set the
capital: see "With every risk on" for that share.

## Operational risk

The loss from failed processes, people and systems (section 6.7).

- The number of failures in a year is Poisson with mean 0.1
  (`operational.frequency`), doubled in a year with any catastrophe loss
  (`operational.catastrophe_multiplier`), because controls fail more often
  under strain.
- Each failure's cost is lognormal, set by two points: half cost less than 3
  (`operational.typical_cost`), and one in twenty costs more than 15
  (`operational.severe_cost`).
- Gross equals net. The column has its own random stream, one generator per
  (seed, simulated year), so the results are the same on any number of
  threads and do not depend on the link or on inflation.
- `--without operational` removes the column and leaves the others unchanged.

With the multiplier at 1, the column's 99.5% VaR is about 15.5: the severe cost
of 15, and a little more for years with two failures. Failures average 0.1 a
year without a catastrophe and 0.2 in a year with one. At the defaults
(multiplier 2; 100,000 years, seed 2026) the column has a mean of 0.58, a
standard deviation of 2.80 and a 99.5% VaR of 16.9.

## With every risk on

`julia --project=. -t auto scripts/run_model.jl` at the defaults gives a VaR of
199.4 and a TVaR of 230.1, so required capital is 109.4 on VaR and 140.1 on
TVaR. The risks on are premium, reserve, market, reinsurer default and
operational risk. The TVaR split is 53.8 property, 56.0 liability, 4.5
`reserve_property`, 17.1 `reserve_liability`, 7.2 `market_assets`, −2.0
`market_reserves`, 0.8 `default` and 2.6 `operational`. The VaR split is 38.4,
40.9, 4.2, 17.9, 7.6, −2.2, 1.1 and 1.5. The 95% range is 198.1 to 200.8 for
the VaR and 226.7 to 233.4 for the TVaR. The own funds of 60 are well below
required capital on both measures.

## Limitations

- **Invented insurer, invented assumptions.** No value comes from real data,
  and none has been fitted or tested against experience.
- **Other debtors are not modelled.** Only the one reinsurer can fail. Brokers,
  agents and policyholders who owe money are not modelled, nor are disputes
  with the reinsurer or several reinsurers failing at once. Recoveries on past
  storms are taken as collected.
- **No liquidity risk or cross-cutting scenarios.** The timing of cash (paying
  gross claims before the reinsurer pays) and risks that cut across the model,
  such as climate, cyber or legal change (section 6.7), are not modelled apart
  from what the columns already hold.
- **Bonds only, and one yield.** There are no shares, property or currency
  holdings. One yield moves all terms alike, with no mean reversion and no term
  structure, and the yield's own movement is invented.
- **The chain ladder may be the wrong model.** The reserve figures describe
  variation around the chain ladder and assume that it is right (Appendix
  A.5).
- **Only what the triangle has seen.** Causes that the triangle has never
  seen, such as a court ruling or a new kind of claim, are not covered, and
  neither is error in the tail factor.
- **Different horizons for new and old business.** The capital figures take
  new business to its final cost, but old reserves over one year only.
  `scripts/reserve_risk.jl` also runs the reserves off to ultimate.
- **No independent validation.** Nobody other than the builders has checked
  the model (section 9.4).
- **Not an SCR.** The figures are research results for an invented firm, not a
  Solvency Capital Requirement or any other regulatory measure.

## Licence

MIT. See [LICENSE](LICENSE).
