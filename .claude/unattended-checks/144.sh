set -e
# #144: comment only. The comment block directly above "function print_summary" must name
# simulation_range and say that the call "stays" there.
julia -e "$(cat <<'JL'
include(".claude/unattended-checks/audit_tree.jl")
include(".claude/unattended-checks/audit_above.jl")
c = above("scripts/run_model.jl", "function print_summary(")
need(occursin("simulation_range", c) && occursin(r"\bstays\b"i, c), "no comment on print_summary says why the call stays")
need(now_("scripts/run_model.jl") == base("scripts/run_model.jl"), "code changed in scripts/run_model.jl")
JL
)"
