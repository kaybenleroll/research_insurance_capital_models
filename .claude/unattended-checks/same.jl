# Proves: the three scripts' output, years.csv and run.toml are byte for byte as at 85fba91.
# Names the builder must use: none.
function outputs(root)
  d = mktempdir()
  go(s, a...) = read(addenv(`$(Base.julia_cmd()) --project=$root -t 4 $(joinpath(root, "scripts", s)) $a`,
                            "CODE_VERSION" => "x", "IMAGE" => "y"), String)
  r = Pair{String, String}[]
  for (n, a) in (("all", String[]), ("less", ["--no-cover", "--without", "reserve,default"]))
    o = joinpath(d, n)
    push!(r, "run_model $n" => go("run_model.jl", "--years", "2000", "--seed", "7", "--out", o, a...))
    push!(r, "years.csv $n" => read(joinpath(o, "years.csv"), String))
    push!(r, "run.toml $n" => read(joinpath(o, "run.toml"), String))
  end
  push!(r, "compare_links --table" => go("compare_links.jl", "--table"))
  push!(r, "compare_links" => go("compare_links.jl", "--years", "2000", "--seed", "7"))
  push!(r, "reserve_risk" => go("reserve_risk.jl", "--years", "2000", "--seed", "7"))
  r
end
for ((n, a), (_, b)) in zip(outputs(pwd()), outputs(OLD))
  a == b || error("output differs from 85fba91: ", n)
end
