set -e
# #143: comment only. A # comment block above load_run_data (above its docstring) must say that it
# "stays" and name load_reserves. Only load_run_data and DATA_DIR, which the comment is about, are held
# to their c8c3ed2 code: other issues may edit reserve_files and load_reserves.
julia -e "$(cat <<'JL'
include(".claude/unattended-checks/audit_tree.jl")
include(".claude/unattended-checks/audit_def.jl")
ls = readlines("src/Reserving.jl")
i, j = findfirst(startswith("function restated("), ls), findfirst(startswith("function load_run_data("), ls)
need(i !== nothing && j !== nothing && i < j, "restated and load_run_data are not where expected")
c = join((strip(lstrip(l, [' ', '#'])) for l in ls[i:j] if startswith(l, "#")), " ")
need(occursin(r"\bstays\b"i, c) && occursin("load_reserves", c), "no comment above load_run_data says why it stays")
a, b = now_("src/Reserving.jl"), base("src/Reserving.jl")
for n in (:load_run_data, :DATA_DIR)
  need(def(a, n) == def(b, n), "code changed in ", n)
end
JL
)"
