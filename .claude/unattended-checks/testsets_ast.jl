# Proves: nothing itself; finds testsets in the test files, for 116 to 119.
# Names the builder must use: none.
testsets(t) = allnodes(t, x -> ismacro(x, "@testset"))
title(ts) = (a = [y for y in ts.args if y isa String]; isempty(a) ? "" : a[1])
# A testset's body without the testsets nested in it.
own(x) = x isa Expr ? Expr(x.head, Any[own(a) for a in x.args if !ismacro(a, "@testset")]...) : x
own_body(ts) = own(ts.args[end])
function direct(x, out = Any[])
  x isa Expr || return out
  for a in x.args
    ismacro(a, "@testset") ? push!(out, a) : direct(a, out)
  end
  out
end

quiet(f) = redirect_stdio(f; stdout = devnull, stderr = devnull)
passes(box, x) = quiet(() -> try Core.eval(box, x); true catch; false end)
runs_script(x) = has(x, y -> y in (:run_script, :script_run, :script_runs, Symbol("@async")))
# Test helpers (not testsets) which are, or call, something `p` holds for.
function helpers_where(p)
  D = Dict{Symbol, Any}()
  for d in testnodes(x -> fname(x) !== nothing)
    D[fname(d)] = d
  end
  out = Set(n for (n, d) in D if p(d))
  while true
    more = [n for (n, d) in D if !(n in out) && any(h -> names_(d, h), out)]
    isempty(more) && return out
    union!(out, more)
  end
end

# The testsets which mention one of `names`, themselves or through a helper, to be
# run by themselves (with the helpers and the definitions beside them) in the
# module `box`. `change` is applied to every expression first.
function alone(box, names; change = identity)
  Core.eval(box, :(using Test, TOML, Random, Distributions, CapitalModel))
  Core.eval(box, :(include(p) = nothing))
  through = helpers_where(d -> any(n -> names_(d, n), names))
  setup, wanted = Any[], Any[]
  function take(x)
    x isa Expr || return
    if ismacro(x, "@testset")
      title(x) == "CapitalModel" && return foreach(take, direct(x.args[end]))
      !runs_script(x) && any(n -> names_(x, n), [names; collect(through)]) && push!(wanted, x)
    else
      fname(x) === nothing && runs_script(x) || push!(setup, x)
    end
  end
  isfile("test/helpers.jl") && push!(setup, nodoc(parsed("test/helpers.jl")).args...)
  for (f, t) in testfiles()
    basename(f) == "helpers.jl" && continue
    foreach(take, t.args)
  end
  need(!isempty(wanted), "no testset mentions ", names)
  for x in setup
    quiet(() -> try Core.eval(box, change(x)) catch end)
  end
  map(change, wanted)
end

# A criterion "raises an error naming ..., checked by a test": the testsets which
# call `names` are run with the message of one case spoilt, and one must fail.
# `code` defines NAME_w_ for each name, which the testsets then call, through
# `spoil_(f, cases, spoil)`: `spoil(aspect, message)` is the spoilt message.
# `cases` are (case, aspect, what is not checked). Names in `calls` are replaced
# only where they are called, for a type which the tests also name.
function spoilt(names, code, cases; calls = Symbol[])
  box = Module(:Spoilt)
  w(n) = Symbol(n, :_w_)
  callee(f) = f isa Expr && f.head === :. && f.args[end] isa QuoteNode ? f.args[end].value : f
  change(x) = x isa Symbol ? (x in names ? w(x) : x) :
    x isa Expr && x.head === :call && callee(x.args[1]) in calls ?
      Expr(:call, w(callee(x.args[1])), Any[change(a) for a in x.args[2:end]]...) :
    x isa Expr && x.head === :. && x.args[end] isa QuoteNode && x.args[end].value in names ? w(x.args[end].value) :
    x isa Expr ? Expr(x.head, Any[change(a) for a in x.args]...) : x
  Core.eval(box, :(const CASE = Ref(("", ""))))
  Core.eval(box, :(function spoil_(f, cases, spoil)
    try
      f()
    catch e
      e isa ArgumentError && CASE[][1] in cases || rethrow()
      throw(ArgumentError(spoil(CASE[][2], e.msg)))
    end
  end))
  Base.include_string(box, code)
  wanted = alone(box, [names; calls]; change = change)
  catching = helpers_where(d -> has(d, y -> y isa Expr && y.head === :try))
  can_see(x) = has(x, y -> y isa Expr && y.head === :try || y === Symbol("@test_throws")) ||
               any(h -> names_(x, h), catching)
  wanted = filter(can_see, wanted)
  all(x -> passes(box, x), wanted) || fail("the testsets which call ", [names; calls], " do not pass on their own")
  missed = String[]
  for (case, aspect, what) in cases
    Core.eval(box, :(CASE[] = ($case, $aspect)))
    all(x -> passes(box, x), wanted) && push!(missed, what)
  end
  need(isempty(missed), "no test checks: ", join(missed, "; "))
end
