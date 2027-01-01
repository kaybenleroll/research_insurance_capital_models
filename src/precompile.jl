# ---------------------------------------------------------------------------
# Compiling the common paths when the package is precompiled
# ---------------------------------------------------------------------------

# A small run of what the scripts do, so that a new Julia process does not
# compile it again. It has its own seed, leaves no state behind and writes only
# to a temporary directory. The image build copies only src/, so the workload
# is skipped there. A bad data file must not stop the package loading, so a
# failure is a warning; the script that reads the file then reports the fault.
# An interrupt (Ctrl-C) is rethrown, so that it stops the precompilation. Any
# other error is a warning too, even one from a fault in the code rather than
# the data: the package still loads, the workload only saves compile time, and
# the tests and scripts then run the same code and report the fault.
using PrecompileTools: @setup_workload, @compile_workload

@setup_workload begin
  data = DATA_DIR
  if isfile(joinpath(data, "assumptions.toml"))
    try
      @compile_workload begin
        a = load_assumptions(joinpath(data, "assumptions.toml"))
        reserves = load_reserves(a; dir = data)
        y = run_model(a; years = 200, seed = 1, reserves = reserves)
        mktempdir(d -> write_years(joinpath(d, "years.csv"), y))
        for (_, v) in capital_summary(a, y; cover = true)
          fixed(v, 3)
        end
        simulation_range(a; years = 200, seed = 1, reserves = reserves)
        # The same link specs as model_rows in scripts/compare_links.jl, copied
        # rather than shared (issue #142): Julia compiles by type, so a changed
        # rho or df value in the script leaves this workload effective. Only a
        # new link type would need adding in both places, and missing it here
        # would cost compile time alone.
        for spec in ("countermonotone", "independent", "gaussian:0.25", "t:0.25:5", "comonotone")
          z = run_model(a; years = 200, seed = 1, link = parse_link(spec), without = copy(RISKS))
          allocated_capital(z.net, net_premiums(a), 0.9)
          allocated_var_capital(z.net, net_premiums(a), CONFIDENCE)
        end
        link_years(read_years(joinpath(data, "twenty_years.csv")), Independent(); seed = 1)
        for (name, t) in (("property", reserves.property), ("liability", reserves.liability))
          simulate_reserve(t; years = 200, seed = 1, name = name)
          simulate_ultimate(t; years = 200, seed = 1, name = name)
          mack_errors(t)
          merz_wuthrich_errors(t)
        end
      end
    catch e
      e isa InterruptException && rethrow()
      @warn "precompile workload failed; CapitalModel loads without it" exception = (e, catch_backtrace())
    end
  end
end
