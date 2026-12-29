# Proves #119. `119.jl calls`: the tests call each boundary case (seen by watching
# the calls), check the F0008 messages, name `unknown link.type`, say why the
# precompile catch is untested and call payment_pattern. For the F0008 messages,
# a testset which calls the function must hold the fragment in one of its strings:
#   Triangle: "square", "in the future", "tail must", "positive"
#   mack_errors, merz_wuthrich_errors: "four origin years"
#   one_year_result: "next amount"
#   read_triangle: "fields"
# `119.jl rules`: changing
# any one id's rule in RULE_OF_ID fails the testsets that mention RULE_OF_ID.
# `119.jl columns`: the tests fail when a reserve column is doubled for altered
# triangles. Names the builder must use: RULE_OF_ID and the rule names (from
# #119).
include("kit.jl")
include("testsets_ast.jl")
mode = ARGS[1]

if mode == "calls"
  log = tempname()
  watch = """
  import CapitalModel
  function watched_(f, name, key, show_)
    note(s) = open(io -> println(io, name, "|", key, "|", s), $(repr(log)), "a")
    try
      v = f(); note("ok " * show_(v)); v
    catch e
      note("err " * (e isa ArgumentError ? e.msg : string(typeof(e)))); rethrow()
    end
  end
  run_model(a...; k...) = watched_(() -> CapitalModel.run_model(a...; k...), "run_model", get(k, :years, "-"),
                                   y -> string(size(y.gross, 1), " ", size(y.gross, 2)))
  simulation_range(a...; k...) = watched_(() -> CapitalModel.simulation_range(a...; k...), "simulation_range", get(k, :years, "-"), v -> "")
  simulate_reserve(a...; k...) = watched_(() -> CapitalModel.simulate_reserve(a...; k...), "simulate_reserve", get(k, :years, "-"), v -> string(size(v, 1)))
  simulate_ultimate(a...; k...) = watched_(() -> CapitalModel.simulate_ultimate(a...; k...), "simulate_ultimate", get(k, :years, "-"), v -> string(length(v)))
  value_at_risk(x, a...; k...) = watched_(() -> CapitalModel.value_at_risk(x, a...; k...), "value_at_risk", length(x), string)
  tail_value_at_risk(x, a...; k...) = watched_(() -> CapitalModel.tail_value_at_risk(x, a...; k...), "tail_value_at_risk", length(x), string)
  """
  root = tree("HEAD")
  # A qualified call is watched too.
  for f in files(joinpath(root, "test"))
    write(f, replace(read(f, String),
      r"\b(?:CapitalModel|M)\.(run_model|simulation_range|simulate_reserve|simulate_ultimate|value_at_risk|tail_value_at_risk)\b" => s"\1"))
  end
  runtests = joinpath(root, "test", "runtests.jl")
  write(runtests, watch * read(runtests, String))
  r = suite(root)
  need(r.status == 0, "the tests fail while their calls are watched: ", tail_(r.out * r.err))
  seen = Set(readlines(log))
  negative = "err years must be at least 0, got -1"
  want = ["run_model|-1|$negative", "run_model|0|ok 0 8", "run_model|1|ok 1 8",
          "simulation_range|-1|$negative", "simulation_range|0|err need at least one value",
          "simulate_reserve|-1|$negative", "simulate_reserve|0|ok 0", "simulate_reserve|1|ok 1",
          "simulate_ultimate|-1|$negative", "simulate_ultimate|0|ok 0", "simulate_ultimate|1|ok 1",
          "value_at_risk|1|ok 5.0", "tail_value_at_risk|1|ok 5.0"]
  missing_ = [w for w in want if !(w in seen)]
  need(isempty(missing_), "no test makes these calls (function|years or length|result): ", missing_)

  need(any(contains("unknown link.type"), [s for (_, t) in testfiles() for s in strings(t)]), "no test names `unknown link.type`")
  cm = [c for f in files("test") for c in comments(f)]
  need(any(c -> occursin(r"precompil"i, c), cm), "no comment in test/ says why the precompile catch is untested")
  need(!isempty(testnodes(x -> iscall(x, :payment_pattern))), "no test calls payment_pattern")
  bare(x, names) = ismacro(x, "@test_throws") && :ArgumentError in x.args && has(x, y -> any(n -> iscall(y, n), names))
  left = testnodes(x -> bare(x, (:Triangle, :mack_errors, :merz_wuthrich_errors, :one_year_result)))
  need(isempty(left), length(left), " refusals of Triangle, the error formulas or one_year_result check no message")
  for (_, t) in testfiles(), s in testsets(t)
    need(!(!isempty(allnodes(own_body(s), x -> bare(x, (:read_triangle,)))) &&
           any(contains("2,60,90\n3,56,,"), strings(own_body(s)))), "the short row of read_triangle checks no message")
  end
  bodies = [own_body(s) for (_, t) in testfiles() for s in testsets(t)]
  for (name, fragments) in ((:Triangle, ("square", "in the future", "tail must", "positive")),
                            (:mack_errors, ("four origin years",)), (:merz_wuthrich_errors, ("four origin years",)),
                            (:one_year_result, ("next amount",)), (:read_triangle, ("fields",)))
    for f in fragments
      need(any(b -> has(b, x -> iscall(x, name)) && any(contains(f), strings(b)), bodies),
           "no testset which calls ", name, " checks a message with \"", f, "\"")
    end
  end
  keeps_assertions()

elseif mode == "rules"
  using CapitalModel
  box = Module(:Rules)
  Core.eval(box, :(using Test, TOML, Random, Distributions, CapitalModel))
  Core.eval(box, :(include(p) = nothing))
  # The testsets' surroundings: the helpers and the definitions beside them.
  setup, wanted = Any[], Any[]
  isfile("test/helpers.jl") && push!(setup, nodoc(parsed("test/helpers.jl")).args...)
  for (f, t) in testfiles()
    basename(f) == "helpers.jl" && continue
    for x in t.args
      x isa Expr || continue
      outer = ismacro(x, "@testset") && title(x) == "CapitalModel"
      if ismacro(x, "@testset") && !outer
        has(x, y -> y === :RULE_OF_ID || (y isa QuoteNode && y.value === :RULE_OF_ID)) && push!(wanted, x)
      elseif !outer
        has(x, y -> y in (:run_script, :script_run, :script_runs, Symbol("@async"))) && fname(x) === nothing || push!(setup, x)
      end
    end
  end
  need(!isempty(wanted), "no testset mentions RULE_OF_ID")
  quiet(f) = redirect_stdio(f; stdout = devnull, stderr = devnull)
  for x in setup
    quiet(() -> try Core.eval(box, x) catch end)
  end
  passes(x) = quiet(() -> try Core.eval(box, x); true catch; false end)
  all(passes, wanted) || fail("the testsets which mention RULE_OF_ID do not pass on their own")
  M = CapitalModel
  survived = String[]
  for id in M.ASSUMPTION_IDS
    was = M.RULE_OF_ID[id]
    M.RULE_OF_ID[id] = was === M.AT_LEAST_0 ? M.ZERO_TO_1 : M.AT_LEAST_0
    all(passes, wanted) && push!(survived, id)
    M.RULE_OF_ID[id] = was
  end
  need(isempty(survived), "no test notices a changed rule for ", survived)

else
  root = instantiate(tree("HEAD"))
  must_fail(root, """
  import CapitalModel
  const W0 = Base.get_world_counter()
  Core.eval(CapitalModel, :(function reserve_columns(a::Assumptions, gross::AbstractMatrix, f; kw...)
    out, moved = Base.invoke_in_world(\$W0, reserve_columns, a, gross, f; kw...)
    r, b = kw[:reserves], load_reserves(a)
    same = all(k -> isequal(r[k].paid, b[k].paid) && r[k].tail == b[k].tail, (:property, :liability))
    same || (out[:, 1] .*= 2)
    out, moved
  end))
  length(methods(CapitalModel.reserve_columns)) == 1 || error("reserve_columns has changed its arguments")
  """, "a reserve column is doubled for altered triangles")
end
