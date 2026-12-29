# Proves: the seeded output of the three scripts is byte for byte that of BASE:
# years.csv, the summary and run.toml of run_model.jl, both outputs of
# compare_links.jl and that of reserve_risk.jl, at 2000 years and seed 2026.
# A guard: it passes before any work. Names the builder must use: none.
include("kit.jl")
function outputs(root)
  instantiate(root)
  d = joinpath(mktempdir(), "out")
  function go(script, args...)
    r = sh(addenv(`$(Base.julia_cmd()) --project=$root --threads=4 $(joinpath(root, "scripts", script)) $(collect(String, args))`,
                  "CODE_VERSION" => "fixed", "IMAGE" => "fixed"))
    need(r.status == 0, script, " failed: ", tail_(r.err))
    r.out
  end
  run_ = go("run_model.jl", "--years", "2000", "--seed", "2026", "--out", d)
  meta = replace(read(joinpath(d, "run.toml"), String), r"(?m)^code_version = .*$" => "code_version = -")
  ["run_model.jl summary" => run_, "years.csv" => read(joinpath(d, "years.csv"), String), "run.toml" => meta,
   "compare_links.jl" => go("compare_links.jl", "--years", "2000", "--seed", "2026"),
   "compare_links.jl --table" => go("compare_links.jl", "--table"),
   "reserve_risk.jl" => go("reserve_risk.jl", "--years", "2000", "--seed", "2026")]
end
for ((n, a), (_, b)) in zip(outputs(tree("HEAD")), outputs(tree(BASE)))
  need(a == b, "seeded output differs from ", BASE, ": ", n)
end
