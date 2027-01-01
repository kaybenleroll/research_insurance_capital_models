set -e
# #150: each script argument list once; the shared run_model.jl assertions once, in a helper in
# test/testsets.jl; the /proc reason stays; no assertion lost (the script testsets' passes).
[ "$(cat test/*.jl | grep -c '"--table", "--years", "10"')" = 1 ] || { echo 'CHECK FAILED: "--table", "--years", "10" is not written exactly once'; exit 1; }
for p in 'read_years\(joinpath\([^()]*"years\.csv"' 'readlines\(joinpath\([^()]*"years\.csv"' '^[^#]*[= ]printed_pairs\('; do
  [ "$(grep -cE "$p" test/testsets.jl)" -le 1 ] || { echo "CHECK FAILED: a run_model.jl assertion is still written twice: $p"; exit 1; }
done
grep -qE '^\s*#.*/proc' test/testsets.jl || { echo "CHECK FAILED: the /proc reason is gone"; exit 1; }
julia -e "$(cat <<'JL'
# Argument lists holding an option: two are the same if their literals agree; a computed argument such
# as string(n) matches anything, a variable matches a variable.
walk(f, x) = (f(x); x isa Expr && foreach(a -> walk(f, a), x.args))
seen = []
walk(Meta.parseall(read("test/testsets.jl", String))) do x
  x isa Expr || return
  a = x.head in (:tuple, :vect) ? x.args : x.head === :call && x.args[1] in (:script_run, :run_script) ? x.args[2:end] : return
  script = !isempty(a) && a[1] isa String && endswith(a[1], ".jl") ? a[1] : nothing
  r = script === nothing ? a : a[2:end]
  any(y -> y isa String && startswith(y, "--"), r) && push!(seen, (script, r))
end
same(a, b) = a == b || a isa Expr || b isa Expr || (a isa Symbol && b isa Symbol)
twice = [q for (i, (s, q)) in enumerate(seen) for (t, r) in seen[(i + 1):end]
         if (s == t || length(q) > 1 && nothing in (s, t)) && length(q) == length(r) && all(map(same, q, r))]
isempty(twice) || error("CHECK FAILED: written more than once: ", twice)
JL
)"
. .claude/unattended-checks/audit_load.sh
julia --project=. --threads=4 -e "$(cat <<'JL'
const SCRIPTS = true
include_string(Main, read(".claude/unattended-checks/audit_run.jl", String))
# The testsets which ran a script at c8c3ed2, by title.
old = parsed("testsets.jl", read(`git -c 'safe.directory=*' show c8c3ed2:test/testsets.jl`, String))
pass, bad = go([title(x) for x in old if isset(x) && occursin(r"script_run|run_script", string(x))]...)
println("script testsets: passes ", pass, ", failures ", bad)
need(bad == 0, "a script testset fails")
need(pass >= 211, "only ", pass, " assertions pass in the script testsets, 211 at c8c3ed2")
JL
)"
