# Proves: every reader reports path, file line, column and value; bad rates are refused; valid output unchanged.
# Names the builder must use: none.
include("ast.jl")
include("old.jl")
include("units.jl")
include("sandbox.jl")
new, setup = candidate("test/runtests.jl")
Base.set_active_project(joinpath(OLD, "Project.toml"))
cp("test", joinpath(OLD, "test"); force = true)
onold = load(OLD)
es = top(joinpath(OLD, "test", "runtests.jl"))
new = [x for x in es if istest(x) && !(clean(x) in BEFORE)]
setup = [x for x in es if !istest(x)]
for s in ("read_years", "read_triangle", "read_rates")
  u = filter(x -> mentions(x, s), new)
  isempty(u) && error("#73: no new testset for ", s)
  any(x -> !passes(onold, [x], setup; root = OLD), u) || error("#73: the new tests of ", s, " pass on the old code")
end
Base.set_active_project(joinpath(pwd(), "Project.toml"))
using CapitalModel
dir = mktempdir()
file(text) = (p = joinpath(dir, "in.csv"); write(p, text); p)
function refused(read, text, line, parts...)
  p = file(text)
  m = try
    read(p); error("#73: accepted: ", repr(text))
  catch e
    e isa ArgumentError || rethrow()
    e.msg
  end
  occursin(p, m) && occursin(Regex("line\\D{0,3}" * string(line) * "\\b", "i"), m) ||
    error("#73: message needs the path and line ", line, ": ", m)
  for alternatives in parts
    any(s -> occursin(s, m), alternatives) || error("#73: message lacks ", alternatives, ": ", m)
  end
end
rates(p) = CapitalModel.read_rates(p)
refused(read_years, "year,a_gross,a_net\n\n1,5,4\n\n2,6,abc\n", 5, ["abc"], ["a_net", "column 3"])
refused(read_triangle, "# c\n\norigin_year,paid_1,paid_2\n\n2000,1,2\n# c\n2001,xyz,\n", 7, ["xyz"], ["paid_1", "column 2"])
refused(rates, "# c\ncalendar_year,rate\n\n2000,0.1\n2001,pq\n", 5, ["pq"], ["column rate", "column \"rate\"", "column `rate`", "column 'rate'", "column 2"])
refused(rates, "calendar_year,rate\n\nzz,0.1\n", 3, ["zz"], ["calendar_year", "column 1"])
refused(read_years, "year,a_gross,a_net\n\n1,5\n", 3)
refused(read_triangle, "# c\norigin_year,paid_1,paid_2\n\n2000,1\n", 4)
refused(rates, "calendar_year,rate\n\n2000\n", 3)
refused(rates, "# c\ncalendar_year,rate\n2000,0.1\n\n2000,0.2\n", 5)
for bad in ("-1", "-2", "NaN", "Inf")
  refused(rates, "calendar_year,rate\n\n2000," * bad * "\n", 3)
end
rates(file("calendar_year,rate\n2000,-0.5\n")) == Dict(2000 => -0.5) || error("#73: a rate of -0.5 is valid")
read_years(file("year,a_gross,a_net\nfoo,5,4\n")).net == [4.0;;] || error("#73: the year column must stay unread")
read_triangle(file("origin_year,paid_1,paid_2\nfoo,1,2\nbar,3,\n")).paid[1, 2] == 2 || error("#73: origin_year must stay unread")
include("same.jl")
