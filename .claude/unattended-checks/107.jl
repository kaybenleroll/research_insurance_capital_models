# Proves #107: origin years are checked and kept, restate refuses a rates table
# ending in another year, constructor errors start with the file path (a bad tail
# does not), `last` and the calendar-year `c` are gone or explained, and the tests
# fail when read_triangle or restate is as before.
# Names the builder must use: read_triangle, restate (both as before).
include("kit.jl")
using CapitalModel
table(years) = "origin_year,paid_1,paid_2,paid_3\n$(years[1]),50,75,90\n$(years[2]),60,90,\n$(years[3]),56,,\n"
t = read_triangle(written(table((2000, 2001, 2002))))
for (what, years) in ("out of order" => (2001, 2000, 2002), "newest first" => (2002, 2001, 2000),
                      "with a gap" => (2000, 2001, 2003), "repeated" => (2000, 2001, 2001),
                      "not whole" => (2000, "2001.5", 2002), "not numbers" => (2000, "x", 2002))
  p = written(table(years))
  m = msg(() -> read_triangle(p))
  need(m !== nothing && occursin(p, m), "origin years ", what, ": no ArgumentError naming the file")
end

rates(a, b) = Dict(y => 0.02 for y in a:b)
R = CapitalModel.restate
u = R(t, rates(1995, 2002))
for s in (t, u)
  need(msg(() -> R(s, rates(1995, 2001))) !== nothing, "a rates table ending a year early is accepted")
  need(msg(() -> R(s, rates(1995, 2003))) !== nothing, "a rates table ending a year late is accepted")
end
R(Triangle(t.paid), rates(1, 10))        # a triangle from a matrix has no origin year

for (what, text) in ("non-square" => "origin_year,paid_1,paid_2\n2000,1,2\n2001,1,\n2002,1,\n",
                     "negative cell" => "origin_year,paid_1,paid_2\n2000,1,2\n2001,-1,\n",
                     "future cell filled" => "origin_year,paid_1,paid_2\n2000,1,2\n2001,1,2\n")
  p = written(text)
  m = msg(() -> read_triangle(p))
  need(m !== nothing && startswith(m, p), what, ": the error does not start with the file path: ", m)
end
p = written(table((2000, 2001, 2002)))
m = msg(() -> read_triangle(p; tail = 0.5))
need(m !== nothing && !occursin(p, m), "a bad tail is accepted, or blamed on the file: ", m)

body = Expr(:block, [d.args[2] for d in defs("src")[:restate]]...)
binds(x, s) = has(x, y -> y isa Expr && ((y.head === :(=) && (y.args[1] === s ||
  (y.args[1] isa Expr && y.args[1].head === :call && s in y.args[1].args[2:end]))) ||
  (y.head === :-> && (y.args[1] === s || (y.args[1] isa Expr && s in y.args[1].args)))))
if binds(body, :last) || binds(body, :c)
  need(any(f -> occursin(r"`last`|`c`|shadow"i, new_comments(f)), files("src")),
       "restate still binds `last` or `c` and no new comment says why")
end

root = instantiate(tree("HEAD"))
must_fail(root, base_defs("src/Reserving.jl", :read_triangle), "read_triangle is as before")
must_fail(root, base_defs("src/Reserving.jl", :restate), "restate is as before")
