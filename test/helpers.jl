# Helpers shared by the testsets, one definition each. Included by runtests.jl
# before testsets.jl. A testset which needs something different gives it
# another name.

# --- The assumptions file ---------------------------------------------------

# The one path of the assumptions file in the tests; the scripts read the same file.
const ASSUMPTIONS_FILE = joinpath(@__DIR__, "..", "data", "assumptions.toml")

# The assumptions of the data file, freshly loaded.
data_assumptions() = load_assumptions(ASSUMPTIONS_FILE)

# A copy of the assumptions `a` with the value of each id given replaced:
# with(a, "economy.yield" => 0.05, "market.yield_sd" => 0.0). `a` is not changed.
function with(a, kv...)
  local b = deepcopy(a)
  for (id, v) in kv
    b.entries[id]["value"] = v
  end
  b
end

# The message of the ArgumentError that f() throws, or nothing if it throws none.
function refusal(f)
  try
    f()
  catch e
    e isa ArgumentError || rethrow()
    return e.msg
  end
  nothing
end

# The entry of the list `e` (an assumptions file's [[assumption]] tables) with this id.
entry(e, id) = only(filter(x -> x["id"] == id, e))
# A change for `changed` or `said`: set the value of the entry `id` to `v`.
set(id, v) = e -> (entry(e, id)["value"] = v)

# A copy of the assumptions file with its list of entries changed by `f!`;
# returns the copy's path.
function changed(f!)
  local d = TOML.parsefile(ASSUMPTIONS_FILE)
  f!(d["assumption"])
  local p = tempname()
  open(io -> TOML.print(io, d), p, "w")
  p
end

# The changed copy's path and the message load_assumptions refuses it with
# (nothing if it is accepted).
said(f!) = (local p = changed(f!); (p, refusal(() -> load_assumptions(p))))

# --- Simulated years -----------------------------------------------------------

# The index of the column named `name` among the classes of `y` (a Years), or
# nothing if there is none.
column(y, name) = findfirst(==(name), y.classes)

# Whether every column of `off`, a run with a risk switched off, equals the
# column of the same name in `on`, gross and net.
same_columns(off, on) = all(off.classes) do c
  k, j = column(on, c), column(off, c)
  k !== nothing && on.gross[:, k] == off.gross[:, j] && on.net[:, k] == off.net[:, j]
end

# Whether run_model gives the same net years in one task as in seven
# (300 years, seed 2): the result must not depend on how the work is split.
same_in_one_task_or_seven(a) =
  run_model(a; years = 300, seed = 2, ntasks = 1).net == run_model(a; years = 300, seed = 2, ntasks = 7).net

# --- The claims inflation file ------------------------------------------------

# The calendar year => rate table that read_rates reads from the file at `p`.
rates(p) = CapitalModel.read_rates(p)

# --- Statistics ---------------------------------------------------------------

m(x) = sum(x) / length(x)                                  # mean
sd(x) = sqrt(sum(abs2, x .- m(x)) / (length(x) - 1))       # sample standard deviation
# Pearson's correlation
cor(x, z) = (dx = x .- m(x); dz = z .- m(z); sum(dx .* dz) / sqrt(sum(abs2, dx) * sum(abs2, dz)))
rk(x) = Float64.(invperm(sortperm(x)))                     # ranks, 1 for the smallest
# Equal lengths, and every pair of values within `d` of each other
near(x, z, d) = length(x) == length(z) && all(abs.(collect(x) .- collect(z)) .<= d)

# --- Inflation over a payment pattern ---------------------------------------

# A triangle's payment pattern, worked from its chain-ladder factors and tail:
# the share of the ultimate paid in each development year.
function pattern(tr)
  cum = cumprod([1.0; chain_ladder(tr).factors])
  tr.tail > 1 && push!(cum, cum[end] * tr.tail)
  diff([0.0; cum]) ./ cum[end]
end

# The factor on new business paid over the pattern `w` when the year's inflation
# surprise is `s` and a share `c` of it is carried on to each later year.
carried_factor(w, s, c) = 1 + sum(w[k] * (prod(1 + s * c^(j - 1) for j in 1:k) - 1) for k in eachindex(w))
