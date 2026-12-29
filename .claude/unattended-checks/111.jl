# Proves #111: an unusable --out is refused before anything is simulated, a good
# one holds only years.csv and run.toml, the recorded hashes are of the bytes
# loaded, and a test uses the new unexported load-and-hash function.
# Names the builder must use: none; the function must be new, in src/, unexported,
# call sha256 (itself or through another function) and be used in test/.
include("kit.jl")
using SHA: sha256
root = instantiate(tree("HEAD"))
script = joinpath(root, "scripts", "run_model.jl")

# Run the script as the command line does, for one which guards main(ARGS) with
# `abspath(PROGRAM_FILE) == @__FILE__`.
load = "Core.eval(Base, :(PROGRAM_FILE = $(repr(script))))\ninclude($(repr(script)))"
stop = """
using CapitalModel
Core.eval(CapitalModel, :(simulate_losses(a::Assumptions; kw...) = error("SIMULATION STARTED")))
$load
"""
file = written("not a directory\n")
for out in (file, "/proc")           # /proc takes no new file, even from root
  r = jl(root, "-e", stop, "--", "--years", "200", "--out", out)
  need(r.status != 0, "--out ", out, " is accepted")
  need(!occursin("SIMULATION STARTED", r.out * r.err), "--out ", out, " is refused only after the simulation started")
  out == file && need(occursin(file, r.out * r.err), "the message does not name the path: ", tail_(r.err))
end
need(read(file, String) == "not a directory\n", "the file given as --out was changed")

out = joinpath(mktempdir(), "a", "b")
r = jl(root, script, "--years", "200", "--seed", "1", "--out", out)
need(r.status == 0, tail_(r.err))
need(sort(readdir(out)) == ["run.toml", "years.csv"], "--out holds ", readdir(out))

data = joinpath(root, "data")
names4 = ["assumptions.toml", "claims_inflation.csv", "triangle_property.csv", "triangle_liability.csv"]
want = Dict(first(splitext(f)) * "_sha256" => bytes2hex(sha256(read(joinpath(data, f)))) for f in names4)
change = """
using CapitalModel
const W0 = Base.get_world_counter()
const DONE = Ref(false)
Core.eval(CapitalModel, :(function simulate_losses(a::Assumptions; kw...)
  if !\$DONE[]
    \$DONE[] = true
    for f in \$$(repr(names4))
      open(io -> println(io, "\\n# changed after loading"), joinpath(\$$(repr(data)), f), "a")
    end
  end
  Base.invoke_in_world(\$W0, simulate_losses, a; kw...)
end))
$load
"""
out = mktempdir()
r = jl(root, "-e", change, "--", "--years", "200", "--seed", "1", "--out", out)
need(r.status == 0, tail_(r.err))
need(occursin("changed after loading", read(joinpath(data, "assumptions.toml"), String)), "the data file was not changed")
meta = TOML.parsefile(joinpath(out, "run.toml"))
for (k, v) in want
  need(get(meta, k, "") == v, k, " is not the hash of the bytes that were loaded")
end

using CapitalModel
D = defs("src")
new = new_functions()
function reaches(f, seen = Set{Symbol}())
  push!(seen, f)
  any(x -> (c = called(x); :sha256 in c || any(g -> g in new && !(g in seen) && reaches(g, seen), c)), D[f])
end
loaders = [f for f in new if !(f in names(CapitalModel)) && reaches(f)]
need(!isempty(loaders), "src/ has no new unexported function which loads and hashes")
need(any(f -> !isempty(testnodes(x -> iscall(x, f))), loaders), "no test calls ", loaders)
