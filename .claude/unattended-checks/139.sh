set -e
# #139: a rates file with no rows is refused by name. Assert the message in "read_triangle and
# read_rates refuse a bad layout" and the 0-row years file in "read_years refuses a bad layout".
. .claude/unattended-checks/audit_spoil.sh
. .claude/unattended-checks/audit_load.sh
julia --project=. --threads=4 -e "$(cat <<'JL'
using CapitalModel
msg(f) = try f(); "accepted" catch e; e isa ArgumentError ? e.msg : rethrow() end
d = mktempdir()
foreach(f -> cp(f, joinpath(d, basename(f))), CapitalModel.reserve_files())
p = CapitalModel.reserve_files(d).rates
a = load_assumptions(joinpath(CapitalModel.DATA_DIR, "assumptions.toml"))
for text in ("calendar_year,rate\n", "# c\n\ncalendar_year,rate\n\n")
  write(p, text)
  for got in (msg(() -> CapitalModel.read_rates(p)), msg(() -> load_reserves(a; dir = d)))
    got == "$p: there are no rates below the header" || error("CHECK FAILED: ", got)
  end
end
write(p, "")
msg(() -> CapitalModel.read_rates(p)) == "$p: the header must be calendar_year,rate" || error("CHECK FAILED: empty file message changed")
y = joinpath(d, "years.csv"); write(y, "year,a_gross,a_net\n")
size(read_years(y).net) == (0, 1) || error("CHECK FAILED: header-only years file")
JL
)"
julia --project=. --threads=4 -e "$(cat <<'JL'
const SCRIPTS = false
import CapitalModel
# With NOEMPTY set, a years file read as no rows fails.
function read_years(a...; k...)
  y = CapitalModel.read_years(a...; k...)
  haskey(ENV, "NOEMPTY") && size(y.gross, 1) == 0 && error("spoilt: no rows")
  y
end
include_string(Main, read(".claude/unattended-checks/audit_run.jl", String))
t, u = "read_triangle and read_rates refuse a bad layout", "read_years refuses a bad layout"
need(go(t, u)[2] == 0, "the testsets fail")
ENV["SPOIL"] = "there are no rates"
need(go(t)[2] >= 1, "test/testsets.jl does not assert the new message")
delete!(ENV, "SPOIL"); ENV["NOEMPTY"] = "1"
need(go(u)[2] >= 1, "test/testsets.jl does not assert that a header-only years file reads as 0 rows")
JL
)"
