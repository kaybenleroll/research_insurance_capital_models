# Proves: run_model calls at least 3 new tested, unexported top-level steps that find classes by name; outputs unchanged.
# Names the builder must use: keyword `reserves` of run_model (from #72).
include("ast.jl")
include("old.jl")
include("units.jl")
now, before = topdefs("src"), topdefs(joinpath(OLD, "src"))
new = setdiff(keys(now), keys(before))
steps = [f for f in new if any(d -> has(d.args[2], ==(f)), now[:run_model])]
es = top("test/runtests.jl")
using CapitalModel
length(steps) >= 3 || error("#80: run_model calls ", length(steps), " new functions; the cover, the new business inflation and the assembly each need one")
for f in steps
  f in names(CapitalModel) && error("#80: ", f, " must not be exported")
  any(x -> istest(x) && mentions(x, f), es) || error("#80: no testset calls ", f, " directly")
end
literal(x) = x isa Expr && ((x.head === :ref && length(x.args) >= 3 && any(a -> a isa Int, x.args[3:end])) ||
  (x.head === :call && x.args[1] in (:view, :selectdim) && x.args[end] isa Int))
for f in [:run_model; steps], d in now[f]
  has(d, literal) && error("#80: ", f, " selects a column by a literal number")
end
O = Module(:O)
Base.include(O, joinpath(OLD, "src", "CapitalModel.jl"))
names(CapitalModel) == Base.invokelatest(names, Base.invokelatest(getglobal, O, :CapitalModel)) || error("#80: the exported names changed")
m = only(methods(run_model))
Set(Base.kwarg_decl(m)) == Set([:years, :seed, :link, :cover, :ntasks, :without, :reserves]) && m.nargs == 2 || error("#80: run_model's signature changed")
a = load_assumptions("data/assumptions.toml")
# the classes given in the other order, with no re-pairing and one surprise, so
# that no figure depends on the order of the columns unless it is picked wrongly
run80(c) = Base.invokelatest(run_model, c; years = 2000, seed = 3, link = Independent(), without = ["reserve"])
loss = simulate_losses(a; years = 2000, seed = 3)
const SWAPPED = Losses(reverse(loss.classes), loss.attritional[:, [2, 1]], loss.large[:, [2, 1]], loss.catastrophe[:, [2, 1]])
const PLAIN = loss
Core.eval(CapitalModel, :(inflation_factors(a::Assumptions; years, kw...) = fill(1.1, years)))
# no re-pairing: the link moves the second column's rows, whichever class it is
Core.eval(CapitalModel, :(link_years(y::Years, link::Link; seed) = y))
Core.eval(CapitalModel, :(simulate_losses(a::Assumptions; kw...) = $PLAIN))
given = run80(a)
Core.eval(CapitalModel, :(simulate_losses(a::Assumptions; kw...) = $SWAPPED))
turned = run80(a)
for (m, what) in ((given.gross, :gross), (given.net, :net)), c in given.classes
  k = findfirst(==(c), turned.classes)
  k === nothing && error("#80: column ", c, " is lost when the classes are given in another order")
  isapprox(sort(m[:, findfirst(==(c), given.classes)]), sort(getfield(turned, what)[:, k])) ||
    error("#80: ", c, " ", what, " changes when the classes are given in another order")
end
include("same.jl")
