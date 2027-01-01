set -e -o pipefail
# #140: names the builder must use: possible_rho, possible_df (src/links.jl), possible_tail
# (src/Reserving.jl). Numeric predicates only: the Bool and type tests stay in the value rules.
if grep -nE 'real_within\(v, (-1, 1|0\.1, Inf|1, Inf)' src/assumptions.jl; then
  echo "CHECK FAILED: a bound is still written in src/assumptions.jl"; exit 1
fi
. .claude/unattended-checks/audit_load.sh
b=$(mktemp -d); git -c 'safe.directory=*' archive c8c3ed2 | tar -x -C "$b"
julia --project="$b" -e 'using Pkg; Pkg.instantiate()'
m=$(mktemp); cat > "$m" <<'JL'
using CapitalModel, TOML
M = CapitalModel
data = joinpath(M.DATA_DIR, "assumptions.toml")
function load(id, v)
  d = TOML.parsefile(data)
  for e in d["assumption"]; e["id"] == id && (e["value"] = v); end
  f = tempname(); open(io -> TOML.print(io, d), f, "w")
  try load_assumptions(f); "ok" catch e; replace(e.msg, f => "<p>") end
end
ctor(f) = try f(); "ok" catch e; e.msg end
tri(v) = Triangle([1.0 2.0; 1.0 NaN]; tail = v)
for v in (-1.5, -1, 1, 1.5, NaN, true), id in ("link.rho", "link.reserve_property.rho", "link.reserve_liability.rho")
  println(id, v, "|", load(id, v), "|", ctor(() -> GaussianLink(v)), "|", ctor(() -> TLink(v, 5)))
end
for v in (0.09, 0.1, Inf, NaN, true)
  println("df", v, "|", load("link.degrees_of_freedom", v), "|", ctor(() -> TLink(0.5, v)))
end
for v in (0.99, 1, Inf, NaN, true)
  println("tail", v, "|", load("reserve.liability.tail_factor", v), "|", ctor(() -> tri(v)), "|", ctor(() -> M.check_tail(v)))
end
JL
julia --project="$b" "$m" > "$b.old"; julia --project=. "$m" > "$b.new"
diff "$b.old" "$b.new" || { echo "CHECK FAILED: accept or refuse results changed from c8c3ed2"; exit 1; }
julia --project=. -e "$(cat <<'JL'
# One predicate per bound: replacing it must change both the file rule and the constructor.
using CapitalModel, TOML
M = CapitalModel
all(n -> isdefined(M, n), (:possible_rho, :possible_df, :possible_tail)) || error("CHECK FAILED: predicates missing")
data = joinpath(M.DATA_DIR, "assumptions.toml")
function load(id, v)
  d = TOML.parsefile(data)
  for e in d["assumption"]; e["id"] == id && (e["value"] = v); end
  f = tempname(); open(io -> TOML.print(io, d), f, "w")
  try load_assumptions(f); true catch e; e isa ArgumentError || rethrow(); false end
end
ok(f) = try f(); true catch e; e isa ArgumentError || rethrow(); false end
tri(v) = Triangle([1.0 2.0; 1.0 NaN]; tail = v)
for (name, id, out, within, ctors) in (
    (:possible_rho, "link.rho", 1.5, 0.5, (v -> GaussianLink(v), v -> TLink(v, 5))),
    (:possible_df, "link.degrees_of_freedom", 0.09, 5.0, (v -> TLink(0.5, v),)),
    (:possible_tail, "reserve.liability.tail_factor", 0.99, 1.02, (tri, v -> M.check_tail(v))))
  foreach(Base.delete_method, methods(getfield(M, name)))  # whatever signature it was given
  for (answer, v) in ((false, within), (true, out))  # ends permissive, for the next name
    Core.eval(M, :($name(x...) = $answer))
    Base.invokelatest(load, id, v) == answer || error("CHECK FAILED: the file rule for ", id, " does not use ", name)
    all(c -> Base.invokelatest(ok, () -> c(v)) == answer, ctors) || error("CHECK FAILED: a constructor does not use ", name)
  end
end
JL
)"
