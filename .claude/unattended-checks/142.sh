set -e
# #142: comment only. The comment in src/precompile.jl must name compare_links and say that
# only a "new link type" would need adding in both places.
julia -e "$(cat <<'JL'
include(".claude/unattended-checks/audit_tree.jl")
c = join((strip(lstrip(l, [' ', '#'])) for l in eachline("src/precompile.jl") if startswith(lstrip(l), "#")), " ")
need(occursin("compare_links", c) && occursin(r"new link type"i, c), "src/precompile.jl does not record why the copy is acceptable")
for f in ("src/precompile.jl", "scripts/compare_links.jl")
  need(now_(f) == base(f), "code changed in ", f)
end
JL
)"
