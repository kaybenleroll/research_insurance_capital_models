# Proves: new tests notice a changed message of the assumption, years and value-at-risk checks.
# Names the builder must use: none.
include("ast.jl")
include("old.jl")
include("units.jl")
include("sandbox.jl")
include("mutate81.jl")
for (fun, frag, key) in ((nothing, "[[assumption]] tables", "load_assumptions"), (nothing, "is not a table", "load_assumptions"),
    (nothing, "id that is not text", "load_assumptions"), (nothing, "must be text", "load_assumptions"),
    (nothing, "alternatives must be an array", "load_assumptions"), (nothing, "carry_over must be a number", "load_assumptions"),
    (nothing, "value must be a number of at least 0", "load_assumptions"), (nothing, "must be a number between -1 and 1", "load_assumptions"),
    (nothing, "must be a number between 0 and 1", "load_assumptions"), (nothing, "unknown id", "load_assumptions"),
    (:read_years, "is empty", "read_years"), (:read_years, "header must be year", "read_years"),
    (:read_years, "_gross and _net", "read_years"), (:read_years, "fields, expected", "read_years"),
    (:value_at_risk, "strictly between 0 and 1", "value_at_risk"), (:value_at_risk, "at least one value", "value_at_risk"),
    (:tail_count, "at least one value", "tail_value_at_risk"), (:allocated_capital, "one premium per class", "allocated_capital"))
  hits = Ref(0)
  try_one(string(fun, ": ", frag), key, message(fun, frag, hits), hits)
end
found >= 6 || error("#81: only ", found, " of the input checks were found")
isempty(survived) || error("#81: no test notices a changed message of: ", join(survived, "; "))
