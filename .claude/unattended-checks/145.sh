set -e
# #145: comments only. The gamma_draw comment must say "a negative mean is returned as 0"; the
# default_losses docstring drops 70; a test comment gives asin(0.25).
julia -e "$(cat <<'JL'
include(".claude/unattended-checks/audit_tree.jl")
include(".claude/unattended-checks/audit_def.jl")
include(".claude/unattended-checks/audit_above.jl")
c = above("src/Reserving.jl", "function gamma_draw(")
need(occursin(r"negative mean[^.]*returned as 0"i, c), "the gamma_draw comment does not say a negative mean is returned as 0")
m = match(r"\"\"\"((?:(?!\"\"\").)*)\"\"\"\s*function default_losses"s, read("src/reinsurer_default.jl", String))
need(m !== nothing && occursin("reinsurance.property.limit", m[1]) && !occursin(r"\b70\b", m[1]), "the default_losses docstring still states 70 or is gone")
need(any(f -> any(l -> occursin(r"#.*asin\(0\.25\)", l), eachline(f)), filter(endswith(".jl"), readdir("test"; join = true))), "no test comment gives the source of 0.483")
for (f, n) in (("src/Reserving.jl", :gamma_draw), ("src/reinsurer_default.jl", :default_losses))
  need(def(now_(f), n) == def(base(f), n), "code changed in ", n)
end
JL
)"
