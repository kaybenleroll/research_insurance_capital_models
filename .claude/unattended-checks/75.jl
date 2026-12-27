# Proves: ids are not typed by hand and no rule is chosen by an if/elseif chain; at least 4 new tested helpers; files accepted and rejected as at 85fba91.
# Names the builder must use: none.
include("ast.jl")
include("old.jl")
include("units.jl")
ids = Any[]
foreach(t -> walk(x -> x isa Expr && x.head === :(=) && x.args[1] === :ASSUMPTION_IDS && push!(ids, x.args[2]), t), code("src"))
rhs = only(ids)
values_of = Dict{Symbol, Any}()
foreach(t -> walk(x -> x isa Expr && x.head === :(=) && x.args[1] isa Symbol && (values_of[x.args[1]] = x.args[2]), t), code("src"))
# follow plain aliases: ids typed by hand under another name are still typed by hand
function typed(x, depth = 0)
  depth > 5 && return false
  x isa Symbol && return haskey(values_of, x) && typed(values_of[x], depth + 1)
  x isa Expr || return false
  x.head === :call && x.args[1] in (:collect, :copy, :String) && return typed(x.args[end], depth + 1)
  has(x, a -> a isa String) && !has(x, a -> a === :(=>))
end
typed(rhs) && error("#75: ASSUMPTION_IDS is still a list typed by hand")
now, before = topdefs("src"), topdefs(joinpath(OLD, "src"))
new = Set(setdiff(keys(now), keys(before)))
consts = Dict{Symbol, Any}()
foreach(t -> walk(x -> x isa Expr && x.head === :const && x.args[1] isa Expr && x.args[1].args[1] isa Symbol && (consts[x.args[1].args[1]] = x.args[1].args[2]), t), code("src"))
seen = Set{Symbol}()
function reach(x)
  x isa Expr ? foreach(reach, x.args) : x isa Symbol && !(x in seen) && (haskey(now, x) || haskey(consts, x)) && begin
    push!(seen, x)
    foreach(reach, get(now, x, []))
    haskey(consts, x) && reach(consts[x])
  end
end
foreach(reach, now[:load_assumptions])
helpers = intersect(seen, new)
es = top("test/runtests.jl")
direct = filter(h -> any(x -> mentions(x, h), es), collect(helpers))
length(direct) >= 4 || error("#75: load_assumptions must use at least 4 new helpers which tests call by name, found ", direct)
any(d -> has(d, x -> x isa Expr && x.head === :elseif), now[:load_assumptions]) && error("#75: load_assumptions still holds an if/elseif chain")
# nor may a helper choose a rule by a chain of conditions on literal ids
known = Set{String}()
for e in eachmatch(r"^id = \"([^\"]+)\""m, read("data/assumptions.toml", String))
  push!(known, e.captures[1])
end
length(known) > 30 || error("#75: could not read the ids")
chain(x) = x isa Expr && x.head in (:if, :elseif) && length(x.args) == 3 && x.args[3] isa Expr && x.args[3].head in (:if, :elseif)
names_id(x, depth = 0) = has(x, a -> (a isa String && a in known) ||
  (depth < 2 && a isa Symbol && a !== :ASSUMPTION_IDS && haskey(values_of, a) && names_id(values_of[a], depth + 1)))
byid(x) = chain(x) && (names_id(x.args[1]) || names_id(x.args[3].args[1]))
for f in seen, d in get(now, f, [])
  has(d, byid) && error("#75: ", f, " still chooses a rule by an if/elseif chain over ids")
end
using CapitalModel
any(n -> n in names(CapitalModel), helpers) && error("#75: the helpers must not be exported")
O = Module(:O)
Base.include(O, joinpath(OLD, "src", "CapitalModel.jl"))
oc = Base.invokelatest(getglobal, O, :CapitalModel)
Base.invokelatest(getglobal, CapitalModel, :ASSUMPTION_IDS) == Base.invokelatest(getglobal, oc, :ASSUMPTION_IDS) || error("#75: ASSUMPTION_IDS changed")
using TOML
base = TOML.parsefile("data/assumptions.toml")["assumption"]
p = tempname()
function outcome(f, doc)
  open(io -> TOML.print(io, doc), p, "w")
  try
    a = f(p); "ok " * string(sort(collect(a.entries); by = first))
  catch e
    sprint(showerror, e)
  end
end
function same(label, change)
  l = deepcopy(base); change(l)
  doc = Dict("assumption" => l)
  x = outcome(load_assumptions, doc)
  y = Base.invokelatest(outcome, q -> Base.invokelatest(oc.load_assumptions, q), doc)
  x == y || error("#75: differs from 85fba91 for ", label, ": ", x, " / ", y)
end
values_ = Any[-2, -1, -0.5, 0, 0.05, 0.1, 0.5, 1, 1.0, 1.5, 2, 1000, true, false, "x", "t", Inf, -Inf, NaN, Any[]]
for i in eachindex(base), v in values_
  same((base[i]["id"], v), l -> (l[i]["value"] = v))
end
fields = ["id", "value", "unit", "owner", "reason", "alternatives", "disproof", "invented", "gap_reason"]
for i in eachindex(base), f in fields
  same((base[i]["id"], "no " * f), l -> delete!(l[i], f))
  same((base[i]["id"], "bad " * f), l -> (l[i][f] = 7))
end
for i in eachindex(base)
  same((i, "missing"), l -> deleteat!(l, i))
  same((i, "repeated"), l -> push!(l, copy(l[i])))
  same((i, "two faults"), l -> (l[i]["value"] = -7; delete!(l[mod1(i + 1, length(l))], "owner")))
  same((i, "two more"), l -> (l[i]["unit"] = 1; l[i]["value"] = true; deleteat!(l, mod1(i + 5, length(l)))))
  same((i, "not a table"), l -> (l[mod1(i + 2, length(l))]["value"] = -7; l[i] = Dict("id" => "nope")))
end
for doc in (Dict("x" => 1), Dict("assumption" => 1), Dict("assumption" => [1]), Dict("assumption" => []))
  outcome(load_assumptions, doc) == Base.invokelatest(outcome, q -> Base.invokelatest(oc.load_assumptions, q), doc) || error("#75: differs for ", doc)
end
include("same.jl")
