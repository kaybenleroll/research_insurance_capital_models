# Proves: 0.995, the discount multiplier and the carry-over step are each written once; outputs unchanged.
# Names the builder must use: none.
include("ast.jl")
include("old.jl")
trees = [code("src"); code("scripts")]
lit = Ref(0); named = Ref(0)
foreach(t -> walk(x -> (x === 0.995 && (lit[] += 1);
  x isa Expr && x.head === :const && x.args[1] isa Expr && x.args[1].args[end] === 0.995 && (named[] += 1)), t), trees)
lit[] == 1 && named[] == 1 || error("#77: 0.995 must appear once, in a const; found ", lit[], " literals, ", named[], " in a const")
plus1(x) = x isa Expr && x.head === :call && x.args[1] === :+ && 1 in x.args
divs = Ref(0); carry = Ref(0)
foreach(t -> walk(x -> begin
  x isa Expr && x.head === :call || return
  x.args[1] === :/ && length(x.args) == 3 && plus1(x.args[2]) && plus1(x.args[3]) && (divs[] += 1)
  e = x.args[end]
  x.args[1] === :^ && e isa Expr && e.head === :call && e.args[1] === :- && e.args[end] === 1 && (carry[] += 1)
end, t), code("src"))
divs[] <= 1 || error("#77: the discount multiplier is written ", divs[], " times")
carry[] <= 1 || error("#77: the carry-over step is written ", carry[], " times")
using CapitalModel
:CONFIDENCE in names(CapitalModel) && error("#77: the constant must not be exported")
O = Module(:O)
Base.include(O, joinpath(OLD, "src", "CapitalModel.jl"))
names(CapitalModel) == Base.invokelatest(names, Base.invokelatest(getglobal, O, :CapitalModel)) || error("#77: the exported names changed")
doc = Ref("")
foreach(f -> walk(x -> isdoc(x) && fname(x.args[end]) === :run_model && (doc[] = string(x.args[end - 1])), parsed(f)), files("src"))
top_ = topdefs("src")
reached = Set{Symbol}()
visit(x) = x isa Expr ? foreach(visit, x.args) : x isa Symbol && haskey(top_, x) && !(x in reached) && (push!(reached, x); foreach(visit, top_[x]))
visit(:run_model)
through = any(f -> f !== :value_payments && any(d -> has(d.args[2], ==(:value_payments)), top_[f]), reached)
!through && occursin(r"start-of-year\s+value\s*\(`value_payments`\)", doc[]) &&
  error("#77: the run_model docstring says reserves are valued with value_payments, and they are not")
include("same.jl")
