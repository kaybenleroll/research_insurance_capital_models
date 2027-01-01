set -e
# #138: paid columns must be paid_1.. in order. In the testset "read_triangle and read_rates refuse a bad
# layout", compare the new message, through read_triangle, for a wrong name and for reordered columns.
. .claude/unattended-checks/audit_load.sh
julia --project=. --threads=4 -e "$(cat <<'JL'
using CapitalModel
d = mktempdir(); p = joinpath(d, "t.csv")
body = "\n1,50,75,90\n2,60,90,\n3,56,,\n"
said(text) = (write(p, text); try read_triangle(p); "accepted" catch e; e isa ArgumentError ? e.msg : rethrow() end)
bad = []
for (header, ln, col, found) in (
    ("origin_year,incurred_1,incurred_2,incurred_3", 1, 2, "incurred_1"),
    ("origin_year,paid_3,paid_2,paid_1", 1, 2, "paid_3"), ("origin_year,a,a,", 1, 2, "a"),
    ("origin_year,paid_1,paid_3,paid_2", 1, 3, "paid_3"), ("origin_year,Paid_1,paid_2,paid_3", 1, 2, "Paid_1"),
    ("origin_year,paid_1,paid_2,paid_3,", 1, 5, ""), ("# c\n\norigin_year,paid_1,x,paid_3", 3, 3, "x"))
  want = "$p: line $ln: column $col of the header must be paid_$(col - 1), got \"$found\""
  got = said(header * body)
  got == want || push!(bad, header => got)
end
isempty(bad) || error("CHECK FAILED: ", bad)
said("year,paid_1,paid_2,paid_3" * body) == "$p: line 1: the header must start with origin_year" || error("CHECK FAILED: old message changed")
said("origin_year, paid_1 , paid_2, paid_3" * body) == "accepted" || error("CHECK FAILED: spaces refused")
load_reserves(load_assumptions(joinpath(CapitalModel.DATA_DIR, "assumptions.toml")))
foreach(read_triangle, readdir(joinpath(pkgdir(CapitalModel), "test", "fixtures"); join = true))
JL
)"
julia --project=. --threads=4 -e "$(cat <<'JL'
const SCRIPTS = false
import CapitalModel
# HIT=order spoils the new message for reordered paid_k columns, HIT=name for any other wrong name.
function read_triangle(path; kw...)
  try
    CapitalModel.read_triangle(path; kw...)
  catch e
    hit = get(ENV, "HIT", "")
    e isa ArgumentError && hit != "" && occursin("of the header must be", e.msg) || rethrow()
    h = strip.(split(first(l for l in eachline(path) if !isempty(strip(l)) && !startswith(strip(l), "#")), ','))[2:end]
    (sort(h) == sort(["paid_$k" for k in eachindex(h)])) == (hit == "order") && throw(ArgumentError("SPOILT"))
    rethrow()
  end
end
include_string(Main, read(".claude/unattended-checks/audit_run.jl", String))
t = "read_triangle and read_rates refuse a bad layout"
need(go(t)[2] == 0, "the testset fails")
for (hit, what) in ("order" => "reordered columns", "name" => "a wrong column name")
  ENV["HIT"] = hit
  need(go(t)[2] >= 1, "the testset does not assert the new message for ", what)
end
JL
)"
