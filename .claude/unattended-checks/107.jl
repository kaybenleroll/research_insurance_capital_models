# Proves #107: origin years are checked and kept, restate refuses a rates table
# ending in another year, constructor errors start with the file path (a bad tail
# does not), `last` and the calendar-year `c` are gone or explained, and the tests
# fail when read_triangle or restate is as before.
# The tests must also make each refusal the criteria list, seen by watching their
# calls of read_triangle and restate and reading the file or rates given. It must
# also check that the message names the file (or, for a bad tail, does not): the
# testsets are run again with that message spoilt. A renamed `last` must be gone
# from restate's docstring too.
# Names the builder must use: read_triangle, restate (both as before).
include("kit.jl")
include("testsets_ast.jl")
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
binds(body, :last) || need(!occursin(r"`last\b", docstring(:restate)), "the docstring of restate still defines `last`")

root = instantiate(tree("HEAD"))
faults = raw"""
function faults_(p, k)
  l = [strip.(split(s, ',')) for s in eachline(p) if !isempty(strip(s)) && !startswith(strip(s), "#")]
  length(l) > 1 || return String[]
  rows = l[2:end]
  y = [tryparse(Int, r[1]) for r in rows]
  out = String[]
  if any(isnothing, y)
    push!(out, "a year that is not whole")
  elseif !allunique(y)
    push!(out, "a repeated year")
  elseif !issorted(y)
    push!(out, "years out of order")
  elseif any(!=(1), diff(y))
    push!(out, "a gap in the years")
  end
  any(c -> startswith(c, "-"), [c for r in rows for c in r[2:end]]) && push!(out, "a negative cell")
  length(rows) == length(l[1]) - 1 || push!(out, "a non-square table")
  get(k, :tail, 1) < 1 && push!(out, "a bad tail")
  out
end
"""
watch = faults * raw"""
function read_triangle_w_(p; k...)
  found = try faults_(p, k) catch; String[] end
  what = isempty(found) ? "good" : join(found, "&")
  outcome_("read_triangle|" * what, () -> CapitalModel.read_triangle(p; k...); path = String(p))
end
# Whether the rates end before or after the triangle's latest origin year, which
# is the one end at which restate accepts them.
function side_(t, rates)
  lo, hi = extrema(keys(rates))
  ok = [d for d in -30:30 if (try CapitalModel.restate(t, Dict(y => 0.0 for y in (lo - 50):(hi + d))); true catch; false end)]
  length(ok) == 1 || return "either"
  ok[1] > 0 ? "before" : ok[1] < 0 ? "after" : "at"
end
restate_w_(t, rates) = outcome_("restate|" * side_(t, rates), () -> CapitalModel.restate(t, rates))
"""
seen = watched(watch, :read_triangle, :restate)
refused(fault) = any(s -> (p = split(s, '|'); p[1] == "read_triangle" && fault in split(p[2], '&') && p[3] == "err named"), seen)
for fault in ("years out of order", "a gap in the years", "a repeated year", "a year that is not whole",
              "a negative cell", "a non-square table")
  need(refused(fault), "no test sees read_triangle refuse ", fault, " with an error naming the file")
end
need("read_triangle|a bad tail|err unnamed" in seen, "no test sees a bad tail refused without the file's name")
for side in ("before", "after")
  need(any(startswith("restate|$side|err"), seen), "no test sees restate refuse rates ending ", side, " the latest origin year")
end
wrap = faults * raw"""
function read_triangle_w_(p; k...)
  found = try faults_(p, k) catch; String[] end
  spoil_(() -> CapitalModel.read_triangle(p; k...), found,
         (aspect, m) -> aspect == "named" ? m * " " * String(p) : replace(m, String(p) => "?"))
end
"""
cases = [(f, "file", "that read_triangle's error for " * f * " names the file")
         for f in ("years out of order", "a gap in the years", "a repeated year", "a year that is not whole",
                   "a negative cell", "a non-square table")]
push!(cases, ("a bad tail", "named", "that the error for a bad tail does not name the file"))
spoilt([:read_triangle], wrap, cases)
push!(PASSED, root)      # the watched run has just passed them
must_fail(root, base_defs("src/Reserving.jl", :read_triangle), "read_triangle is as before")
must_fail(root, base_defs("src/Reserving.jl", :restate), "restate is as before")
