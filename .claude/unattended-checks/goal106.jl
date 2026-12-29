# Proves: one cheap marker for each of #107 to #113 and #116 to #119; run after
# the tests. Names the builder must use: none beyond those of the issue checks.
include("kit.jl")
include("testsets_ast.jl")
using CapitalModel
text = [s for (_, t) in testfiles() for s in strings(t)]
need(msg(() -> read_triangle(written("origin_year,paid_1,paid_2\n2001,1,2\n2000,1,\n"))) !== nothing, "#107: years out of order are read")
need(count(contains("ntasks must be at least 1"), [s for f in files("src") for s in strings(nodoc(parsed(f)))]) == 1, "#108: the ntasks guard is repeated")
need(msg(() -> read_years(written("year,a_gross,a_net\n1,NaN,4\n"))) !== nothing, "#109: NaN is read")
need(occursin(r"data\s+directory|DATA_DIR|`data/?`|repository's\s+`?data"i, string(@doc run_model)), "#110: run_model's docstring does not say where reserves come from")
new = new_functions()
D = defs("src")
need(any(f -> any(x -> :sha256 in called(x), D[f]), new), "#111: no new function in src/ hashes what it loads")
need(!any(f -> any(==("data"), strings(nodoc(parsed(f)))), files("scripts")), "#112: a script builds its own data path")
need(occursin(r"interrupt"i, new_comments("src/precompile.jl")), "#113: the precompile catch does not mention interrupts")
need(isfile("test/helpers.jl"), "#116: no test/helpers.jl")
need(!any(s -> title(s) == "Gross TVaR", [s for (_, t) in testfiles() for s in testsets(t)]), "#117: testsets are not renamed")
need(any(contains("unknown risk"), text), "#118: the unknown risk usage error is not tested")
need(any(contains("unknown link.type"), text), "#119: unknown link.type is not tested")
