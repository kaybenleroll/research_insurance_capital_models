# Proves: one cheap marker for each of #72 to #83; run after Pkg.test().
# Names the builder must use: keyword `reserves`, `y5`, `@test Threads.nthreads() > 1`.
include("ast.jl")
include("units.jl")
using CapitalModel
es = parsed("test/runtests.jl").args
count(istest, es) == 1 || error("#82: not one outer testset")
all(s -> any(x -> mentions(x, s), es), ("compare_links", "reserve_risk", "run_model.jl")) || error("#83: a script is not run by the tests")
any(x -> mentions(x, "y5"), es) || error("#79: no y5")
:reserves in Base.kwarg_decl(only(methods(run_model))) || error("#72: run_model takes no reserves")
p = tempname(); write(p, "year,a_gross,a_net\n1,5,x\n")
m = try read_years(p); "" catch e; e isa ArgumentError ? e.msg : "" end
occursin(p, m) && occursin("line", m) || error("#73: bad cell is not located")
run(pipeline(ignorestatus(`$(Base.julia_cmd()) --project=. scripts/compare_links.jl --table --years 1`), stdout = devnull, stderr = devnull)).exitcode == 2 || error("#74: --table takes --years")
any(x -> mentions(x, "unknown id"), es) || error("#81: the unknown id message is not tested")
src = code("src")
any(t -> has(t, x -> x isa Expr && x.head === :(=) && x.args[1] === :ASSUMPTION_IDS && x.args[2] isa Expr && x.args[2].head === :vect), src) && error("#75: ids typed by hand")
k = Ref(0); foreach(t -> walk(x -> x isa Expr && x.head === :macrocall && occursin("@spawn", string(x.args[1])) && (k[] += 1), t), src)
k[] == 1 || error("#76: @spawn appears ", k[], " times")
k[] = 0; foreach(t -> walk(x -> x === 0.995 && (k[] += 1), t), [src; code("scripts")])
k[] == 1 || error("#77: 0.995 appears ", k[], " times")
any(d -> has(d, x -> x isa Expr && x.head === :ref && length(x.args) == 3 && x.args[3] isa Int), defs("src")[:run_model]) && error("#80: run_model picks a column by number")
countlines("src/CapitalModel.jl") <= 200 || error("#78: CapitalModel.jl is not split")
