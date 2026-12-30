# Proves #111: an unusable --out is refused before anything is simulated, a good
# one holds only years.csv and run.toml, the recorded hashes are of the bytes
# loaded, each of the three reserve data files is read once, and a test changes a
# file after the new unexported load-and-hash function has read it. The tests fail
# when a run with --out naming a file exits 0 or does not name it. main is split
# (something it did at BASE is now done elsewhere: a function added for --out or
# for hashing is not that) or a new comment which mentions main says why not. The
# script passes the reserves it loaded on, and names the data directory to
# reserve_files and load_reserves.
# Names the builder must use: main, run_model and its keyword reserves,
# reserve_files, load_reserves. The load-and-hash function must be new, in src/, unexported,
# call sha256 (itself or through another function) and be used in test/.
include("kit.jl")
include("testsets_ast.jl")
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

# A testset which calls the loader and afterwards writes: the change after loading.
users = union(Set(loaders), helpers_where(d -> any(f -> names_(d, f), loaders)))
writing = (:write, :open, :print, :println, :cp, :mv, :rm, :truncate)
writers = union(Set(writing), helpers_where(d -> any(f -> !isempty(allnodes(d, x -> iscall(x, f))), writing)))
function changes_after(s)
  calls = allnodes(s, x -> x isa Expr && x.head === :call)
  i = findfirst(c -> any(f -> iscall(c, f), users), calls)
  i !== nothing && any(c -> any(f -> iscall(c, f), writers), calls[(i + 1):end])
end
need(any(changes_after, [s for (_, t) in testfiles() for s in testsets(t)]),
     "no testset calls ", loaders, " and then changes a data file")

# main: split, or a comment says why not.
steps = (:parse_link, :assumed_link, :check_without, :run_model, :write_years, :link_spec, :env, :print, :println,
         :capital_summary, :simulation_range)
function of_main(root)
  t = nodoc(parsed(joinpath(root, "scripts", "run_model.jl")))
  d = allnodes(t, x -> fname(x) === :main)
  need(length(d) == 1, "scripts/run_model.jl has no one function main")
  [n for n in steps for _ in allnodes(d[1], x -> iscall(x, n))]
end
now_, then = of_main("."), of_main(tree(BASE))
split_ = any(n -> count(==(n), now_) < count(==(n), then), steps)
need(split_ || occursin(r"\bmain\b|one function"i, new_comments("scripts/run_model.jl")),
     "F0015: main is not split and no new comment in scripts/run_model.jl says why it stays as one function")

# The reserves which are hashed are the ones used.
script_tree = nodoc(parsed("scripts/run_model.jl"))
# A call passes the reserves on when it names them, or splats a variable which was
# given a value which does.
function carries(x, seen = Set{Symbol}())
  names_(x, :reserves) && return true
  any(allnodes(x, y -> y isa Expr && y.head === :...)) do y
    v = y.args[1]
    v isa Symbol && !(v in seen) || return false
    push!(seen, v)
    any(a -> carries(a.args[2], seen), allnodes(script_tree, z -> z isa Expr && z.head === :(=) && z.args[1] === v))
  end
end
for n in (:run_model, :simulation_range), c in allnodes(script_tree, x -> iscall(x, n))
  need(carries(c), "scripts/run_model.jl calls ", n, " without the reserves it loaded")
end
mine = Any[script_tree]
for f in loaders
  append!(mine, D[f])
end
for t in mine
  need(all(c -> length(c.args) >= 2, allnodes(t, x -> iscall(x, :reserve_files))),
       "reserve_files is called without the data directory")
  need(all(c -> length(c.args) >= 3, allnodes(t, x -> iscall(x, :load_reserves))),
       "load_reserves is called without the data directory")
end

# Read once: each CSV is a named pipe which is fed once, so that a second read of
# one never ends. The script reads them with `read` or `open`: a pipe is no `isfile`.
saved, out = mktempdir(), mktempdir()
want = Dict(first(splitext(f)) * "_sha256" => bytes2hex(sha256(read(joinpath(data, f)))) for f in names4)
feeders = map(names4[2:end]) do f
  p = joinpath(data, f)
  mv(p, joinpath(saved, f))
  run(`mkfifo $p`)
  run(`sh -c 'exec cat "$1" > "$2"' sh $(joinpath(saved, f)) $p`; wait = false)
end
err = IOBuffer()
cmd = `$(Base.julia_cmd()) --project=$root --threads=4 $script --years 200 --seed 1 --out $out`
p = run(pipeline(ignorestatus(cmd); stdout = devnull, stderr = err); wait = false)
ended = timedwait(() -> process_exited(p), 180.0) === :ok
ended || kill(p, Base.SIGKILL)
wait(p)
foreach(kill, feeders)
for f in names4[2:end]
  mv(joinpath(saved, f), joinpath(data, f); force = true)
end
need(ended && p.exitcode == 0 && p.termsignal <= 0,
     "with the three reserve data files as named pipes, each fed once, run_model.jl ",
     ended ? "fails" : "never ends", ": a file is read more than once, or not with `read`\n", tail_(String(take!(err))))
meta = TOML.parsefile(joinpath(out, "run.toml"))
for (k, v) in want
  need(get(meta, k, "") == v, k, " is not the hash of the file, read once")
end

# The tests see the refusal of an --out which is a file.
onfile = "i = findfirst(==(\"--out\"), a)\n  if i !== nothing && i < length(a) && isfile(a[i + 1])\n    "
script_mutants(instantiate(tree("HEAD")),
  [run_mutant("run_model.jl", onfile * change * "\n  end", ["--years", "200", "--out", file], what)
   for (what, change) in ("a run with --out naming a file exits 0" => "s = 0",
                          "the message of an --out naming a file does not name it" =>
                            "o, e = replace(o, a[i + 1] => \"?\"), replace(e, a[i + 1] => \"?\")")])
