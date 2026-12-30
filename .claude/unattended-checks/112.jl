# Proves #112: no script or src/precompile.jl spells a data directory, usage
# errors behave as at BASE, parsing is shared or explained, the fixed premiums
# and the narrow export list are explained, and no name is newly exported. No
# option is new in the usage, and the --table figures do not follow the premiums
# of the assumptions.
# Names the builder must use: none. New comments: in compare_links.jl one
# mentioning "assumption"; above `export` one mentioning "script".
include("kit.jl")
scripts = files("scripts")
for f in [scripts; "src/precompile.jl"]
  t = nodoc(parsed(f))
  bad = [s for s in strings(t) if occursin(r"^\.\.[/\\]data|^data[/\\]?$", s)]
  for x in allnodes(t, x -> iscall(x, :joinpath))
    append!(bad, [s for s in x.args[2:end] if s isa String && occursin(r"(^|[/\\])data([/\\]|$)", s)])
  end
  need(isempty(bad), f, " builds its own data path: ", bad)
end

new, old = instantiate(tree("HEAD")), instantiate(tree(BASE))
cases = ["run_model.jl" => a for a in (["--bogus"], ["--years"], ["--years", "x"], ["--years", "0"], ["--seed", "x"],
                                       ["--link", "bad"], ["--link", "gaussian:x"], ["--without", "nope"], ["--out"])]
append!(cases, ["compare_links.jl" => a for a in (["--bogus"], ["--years"], ["--years", "0"], ["--seed", "x"],
                                                  ["--table", "--years", "10"], ["--seed", "3", "--table"])])
append!(cases, ["reserve_risk.jl" => a for a in (["--bogus"], ["--table"], ["--years"], ["--years", "1"], ["--seed", "x"])])
asyncmap(cases; ntasks = 4) do (s, a)
  go(root) = jl(root, joinpath(root, "scripts", s), a...)
  x, y = go(new), go(old)
  need(x.status == 2 && y.status == 2, s, " ", a, ": exit status ", x.status)
  need(split(x.err, '\n')[1] == split(y.err, '\n')[1] && occursin("usage:", x.err) && isempty(x.out),
       s, " ", a, ": the usage error changed: ", tail_(x.err, 500))
  options(t) = Set(m.match for m in eachmatch(r"--[a-z][a-z-]*", t))
  need(issubset(options(x.err), options(y.err)), s, ": the usage names an option which ", BASE, " did not have")
end

table(root) = (r = jl(root, joinpath(root, "scripts", "compare_links.jl"), "--table"); need(r.status == 0, tail_(r.err)); r.out)
before = table(new)
p = joinpath(new, "data", "assumptions.toml")
t = TOML.parsefile(p)
for e in t["assumption"]
  startswith(e["id"], "premium.") && endswith(e["id"], ".gross") && (e["value"] *= 2)
end
open(io -> TOML.print(io, t), p, "w")
need(table(new) == before, "compare_links.jl --table follows the premiums of the assumptions; they are to stay fixed")

trees = [nodoc(parsed(f)) for f in scripts]
lit(n) = sum(t -> length(allnodes(t, x -> x === n)), trees)
if lit(2026) > 1 || lit(100000) > 1 || count(t -> has(t, x -> x isa Expr && x.head === :while), trees) > 1
  need(any(f -> occursin(r"pars|option|share|own|default"i, new_comments(f)), scripts),
       "parsing or defaults are written more than once and no new comment says why")
end
need(occursin(r"assumption"i, new_comments("scripts/compare_links.jl")),
     "no new comment says the --table premiums are deliberately not read from the assumptions")

function exported(root)
  t = nodoc(parsed(joinpath(root, "src", "CapitalModel.jl")))
  Set(s for x in allnodes(t, x -> x isa Expr && x.head in (:export, :public)) for s in x.args)
end
need(issubset(exported("."), exported(old)), "newly exported or public: ", setdiff(exported("."), exported(old)))
l = readlines("src/CapitalModel.jl")
i = findfirst(startswith("export "), l)
need(i !== nothing, "no export line in src/CapitalModel.jl")
j = i - 1
while j >= 1 && (isempty(strip(l[j])) || startswith(strip(l[j]), "#")); global j -= 1; end
need(any(s -> startswith(strip(s), "#") && occursin(r"script"i, s), l[(j + 1):(i - 1)]),
     "no comment above the export list says why the scripts use qualified internal names")
