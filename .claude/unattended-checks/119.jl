# Proves #119. `119.jl calls`: the tests call each boundary case (seen by watching
# the calls), check the F0008 messages, name `unknown link.type`, say why the
# precompile catch is untested, the testsets check the messages of the years
# errors, of the unknown link type and of the F0008 refusals (they are run with
# each spoilt: of the short row, the message "line 3 has 3 fields"), and those
# which mention payment_pattern
# fail when it is wrong for either class alone. For the F0008 messages,
# a testset which calls the function must hold the fragment in one of its strings:
#   Triangle: "square", "in the future", "tail must", "positive"
#   mack_errors, merz_wuthrich_errors: "four origin years"
#   one_year_result: "next amount"
#   read_triangle: "fields"
# `119.jl rules`: changing
# any one id's rule in RULE_OF_ID fails the testsets that mention RULE_OF_ID.
# `119.jl columns`: the tests fail when either reserve column, alone, is doubled
# for altered triangles.
# Names the builder must use: RULE_OF_ID and the rule names (from #119).
include("kit.jl")
include("testsets_ast.jl")
mode = ARGS[1]

if mode == "calls"
  watch = """
  years_(k) = get(k, :years, "-")
  run_model_w_(a...; k...) = outcome_("run_model|\$(years_(k))", () -> CapitalModel.run_model(a...; k...);
                                      show_ = y -> string(size(y.gross, 1), " ", size(y.gross, 2)))
  simulation_range_w_(a...; k...) = outcome_("simulation_range|\$(years_(k))", () -> CapitalModel.simulation_range(a...; k...))
  simulate_reserve_w_(a...; k...) = outcome_("simulate_reserve|\$(years_(k))", () -> CapitalModel.simulate_reserve(a...; k...);
                                             show_ = v -> string(size(v, 1)))
  simulate_ultimate_w_(a...; k...) = outcome_("simulate_ultimate|\$(years_(k))", () -> CapitalModel.simulate_ultimate(a...; k...);
                                              show_ = v -> string(length(v)))
  value_at_risk_w_(x, a...; k...) = outcome_("value_at_risk|\$(length(x))", () -> CapitalModel.value_at_risk(x, a...; k...); show_ = string)
  tail_value_at_risk_w_(x, a...; k...) = outcome_("tail_value_at_risk|\$(length(x))",
                                                  () -> CapitalModel.tail_value_at_risk(x, a...; k...); show_ = string)
  """
  seen = watched(watch, :run_model, :simulation_range, :simulate_reserve, :simulate_ultimate, :value_at_risk,
                 :tail_value_at_risk)
  negative = "err years must be at least 0, got -1"
  want = ["run_model|-1|$negative", "run_model|0|ok 0 8", "run_model|1|ok 1 8",
          "simulation_range|-1|$negative", "simulation_range|0|err need at least one value",
          "simulate_reserve|-1|$negative", "simulate_reserve|0|ok 0", "simulate_reserve|1|ok 1",
          "simulate_ultimate|-1|$negative", "simulate_ultimate|0|ok 0", "simulate_ultimate|1|ok 1",
          "value_at_risk|1|ok 5.0", "tail_value_at_risk|1|ok 5.0"]
  missing_ = [w for w in want if !(w in seen)]
  need(isempty(missing_), "no test makes these calls (function|years or length|result): ", missing_)

  wrap = raw"""
  years_case_(f, k) = f * "|" * string(get(k, :years, "-"))
  spoilt_years_(g, f, k) = spoil_(g, [years_case_(f, k)], (aspect, m) -> "?")
  run_model_w_(a...; k...) = spoilt_years_(() -> CapitalModel.run_model(a...; k...), "run_model", k)
  simulation_range_w_(a...; k...) = spoilt_years_(() -> CapitalModel.simulation_range(a...; k...), "simulation_range", k)
  simulate_reserve_w_(a...; k...) = spoilt_years_(() -> CapitalModel.simulate_reserve(a...; k...), "simulate_reserve", k)
  simulate_ultimate_w_(a...; k...) = spoilt_years_(() -> CapitalModel.simulate_ultimate(a...; k...), "simulate_ultimate", k)
  assumed_link_w_(a) = spoil_(() -> CapitalModel.assumed_link(a), ["assumed_link"], (aspect, m) -> "?")
  """
  cases = [(c, "all", "the message of " * replace(c, "|" => " with years = ")) for c in
           ("run_model|-1", "simulation_range|-1", "simulation_range|0", "simulate_reserve|-1", "simulate_ultimate|-1")]
  push!(cases, ("assumed_link", "all", "the message `unknown link.type`"))
  spoilt([:run_model, :simulation_range, :simulate_reserve, :simulate_ultimate, :assumed_link], wrap, cases)
  # The F0008 refusals: the message of one is spoilt, found by what it says.
  wrap = raw"""
  part_(f, name) = spoil_(f, [name], (aspect, m) -> occursin(aspect, m) ? "?" : m)
  mack_errors_w_(a...; k...) = part_(() -> CapitalModel.mack_errors(a...; k...), "mack_errors")
  merz_wuthrich_errors_w_(a...; k...) = part_(() -> CapitalModel.merz_wuthrich_errors(a...; k...), "merz_wuthrich_errors")
  one_year_result_w_(a...; k...) = part_(() -> CapitalModel.one_year_result(a...; k...), "one_year_result")
  read_triangle_w_(a...; k...) = part_(() -> CapitalModel.read_triangle(a...; k...), "read_triangle")
  Triangle_w_(a...; k...) = part_(() -> CapitalModel.Triangle(a...; k...), "Triangle")
  """
  cases = [(name, fragment, "the message \"" * fragment * "\" of " * name) for (name, fragment) in
           (("Triangle", "square"), ("Triangle", "in the future"), ("Triangle", "tail must"), ("Triangle", "positive"),
            ("mack_errors", "four origin years"), ("merz_wuthrich_errors", "four origin years"),
            ("one_year_result", "next amount"), ("read_triangle", "has 3 fields"))]
  spoilt([:mack_errors, :merz_wuthrich_errors, :one_year_result, :read_triangle], wrap, cases; calls = [:Triangle])
  cm = [c for f in files("test") for c in comments(f)]
  need(any(c -> occursin(r"precompil"i, c), cm), "no comment in test/ says why the precompile catch is untested")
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

  # payment_pattern asserted for both classes: wrong for one class only, the
  # testsets which mention it must fail.
  box = Module(:Patterns)
  wanted = alone(box, [:payment_pattern])
  swapped(x) = x === :payment_pattern ? :pp_ :
    x isa Expr && x.head === :. && x.args[end] == QuoteNode(:payment_pattern) ? :pp_ :
    x isa Expr ? Expr(x.head, Any[swapped(a) for a in x.args]...) : x
  wanted = map(swapped, wanted)
  Core.eval(box, :(const WRONG = Ref{Any}(nothing)))
  Core.eval(box, :(pp_(t) = (w = CapitalModel.payment_pattern(t); isequal(t.paid, WRONG[]) ? reverse(w) : w)))
  all(x -> passes(box, x), wanted) || fail("the testsets which mention payment_pattern do not pass on their own")
  r = Core.eval(box, :(load_reserves(load_assumptions(joinpath(pkgdir(CapitalModel), "data", "assumptions.toml")))))
  for k in (:property, :liability)
    Core.eval(box, :(WRONG[] = $(getproperty(r, k).paid)))
    need(!all(x -> passes(box, x), wanted), "no test notices a wrong payment pattern for ", k)
  end

elseif mode == "rules"
  using CapitalModel
  box = Module(:Rules)
  wanted = alone(box, [:RULE_OF_ID])
  all(x -> passes(box, x), wanted) || fail("the testsets which mention RULE_OF_ID do not pass on their own")
  M = CapitalModel
  survived = String[]
  for id in M.ASSUMPTION_IDS
    was = M.RULE_OF_ID[id]
    M.RULE_OF_ID[id] = was === M.AT_LEAST_0 ? M.ZERO_TO_1 : M.AT_LEAST_0
    all(x -> passes(box, x), wanted) && push!(survived, id)
    M.RULE_OF_ID[id] = was
  end
  need(isempty(survived), "no test notices a changed rule for ", survived)

else
  root = instantiate(tree("HEAD"))
  for (j, class) in ((1, "property"), (2, "liability"))
    must_fail(root, """
    import CapitalModel
    const W0 = Base.get_world_counter()
    Core.eval(CapitalModel, :(function reserve_columns(a::Assumptions, gross::AbstractMatrix, f; kw...)
      out, moved = Base.invoke_in_world(\$W0, reserve_columns, a, gross, f; kw...)
      r, b = kw[:reserves], load_reserves(a)
      same = all(k -> isequal(r[k].paid, b[k].paid) && r[k].tail == b[k].tail, (:property, :liability))
      same || (out[:, $j] .*= 2)
      out, moved
    end))
    length(methods(CapitalModel.reserve_columns)) == 1 || error("reserve_columns has changed its arguments")
    """, "the $class reserve column is doubled for altered triangles")
  end
end
