# Proves: nothing itself; helpers shared by the checks of #107 to #113 and #116 to #119.
# Names the builder must use: none.
# Run from the repository root. BASE is main before the run.
include("ast.jl")                     # instantiates the project; reads source as syntax trees
using TOML

const BASE = "666b0b4"

fail(msg...) = (println(stderr, "CHECK FAILED: ", msg...); exit(1))
need(c, msg...) = c ? nothing : fail(msg...)

# A committed tree (BASE, or HEAD: the code under test) copied to a new directory.
function tree(rev)
  d = mktempdir()
  run(pipeline(`git archive $rev`, `tar -x -C $d`))
  d
end

function sh(cmd)
  o, e = IOBuffer(), IOBuffer()
  p = run(pipeline(ignorestatus(cmd); stdout = o, stderr = e))
  (status = p.exitcode, out = String(take!(o)), err = String(take!(e)))
end
jl(root, args...) = sh(`$(Base.julia_cmd()) --project=$root --threads=4 $(collect(String, args))`)
instantiate(root) = (r = jl(root, "-e", "using Pkg; Pkg.instantiate()"); need(r.status == 0, "instantiate failed: ", r.err); root)
tail_(s, n = 3000) = s[thisind(s, max(1, ncodeunits(s) - n)):end]
# The test command of the run, on the tree at `root`.
suite(root; threads = 4) =
  sh(`$(Base.julia_cmd()) --project=$root --threads=$threads -e "using Pkg; Pkg.instantiate(); Pkg.test()"`)

# Run the tests of a copy with `code` loaded first, which changes the package or a
# script; the tests must then fail. They must first pass without it, or a failure
# would say nothing.
const PASSED = Set{String}()
function must_fail(root, code, what)
  if !(root in PASSED)
    r = suite(root)
    need(r.status == 0, "the tests do not pass before any change\n", tail_(r.out * r.err))
    push!(PASSED, root)
  end
  d = mktempdir()
  mutant, mark = joinpath(d, "mutant.jl"), joinpath(d, "loaded")
  write(mutant, code * "\ntouch($(repr(mark)))\n")
  runtests = joinpath(root, "test", "runtests.jl")
  old = read(runtests, String)
  write(runtests, "include($(repr(mutant)))\n" * old)
  r = suite(root)
  write(runtests, old)
  need(isfile(mark), what, ": the change did not load\n", tail_(r.out * r.err))
  need(r.status != 0, "the tests still pass when ", what, "; a test must fail then")
  need(occursin("Test Summary", r.out * r.err), what, ": the tests did not run\n", tail_(r.out * r.err))
end

# Julia code which, run before the tests, puts BASE's definitions of the named
# functions of `file` in place of the current ones.
function base_defs(file, names...)
  old = joinpath(tree(BASE), file)
  """
  import CapitalModel
  for x in Meta.parseall(read($(repr(old)), String)).args
    x isa Expr || continue
    while x.head === :macrocall && x.args[1] isa GlobalRef; x = x.args[end]; end
    x isa Expr && x.head in (:function, :(=)) || continue
    s = x.args[1]
    while s isa Expr && s.head in (:where, :(::)); s = s.args[1]; end
    s isa Expr && s.head === :call && s.args[1] in $(repr(Symbol.(names))) && Core.eval(CapitalModel, x)
  end
  """
end

# Run the tests of a copy, seeing the calls which the test code makes to `names`
# (not those made inside src/); the tests must pass. `code` defines NAME_w_ for
# each name, which the test code then calls, and notes what it saw with
# outcome_. Returns the lines noted.
function watched(code, names...)
  log, root = tempname(), tree("HEAD")
  qualified = Regex("\\b(?:CapitalModel|M)\\.(" * join(names, "|") * ")\\b")
  for f in files(joinpath(root, "test"))
    write(f, replace(read(f, String), qualified => s"\1_w_"))
  end
  prelude = """
  import CapitalModel
  import TOML
  note_(s...) = open(io -> println(io, replace(string(s...), '\\n' => ' ')), $(repr(log)), "a")
  # Notes "what|ok ..." or "what|err ..."; with a path, whether the error names it.
  function outcome_(what, f; show_ = v -> "", path = nothing)
    try
      v = f(); note_(what, "|ok ", show_(v)); v
    catch e
      m = e isa ArgumentError ? e.msg : string(typeof(e))
      note_(what, "|err ", path === nothing ? m : occursin(path, m) ? "named" : "unnamed")
      rethrow()
    end
  end
  """
  bare = """
  for n in $(repr(Symbol.(names)))
    w = Symbol(n, :_w_)
    Base.isexported(CapitalModel, n) && @eval \$n(a...; k...) = \$w(a...; k...)
  end
  """
  runtests = joinpath(root, "test", "runtests.jl")
  write(runtests, prelude * code * bare * read(runtests, String))
  r = suite(root)
  need(r.status == 0, "the tests fail while their calls are watched: ", tail_(r.out * r.err))
  Set(isfile(log) ? readlines(log) : String[])
end

# The message of the ArgumentError from f(); nothing if f() returns.
function msg(f)
  try
    f()
    nothing
  catch e
    e isa ArgumentError || fail("expected an ArgumentError, got ", sprint(showerror, e))
    e.msg
  end
end
written(text) = (p = tempname(); write(p, text); p)

# Every Julia file of the tests, fixtures aside, as (path, syntax tree without docstrings).
testfiles(root = ".") = [(f, nodoc(parsed(f))) for f in files(joinpath(root, "test"))]
allnodes(x, p) = (out = Any[]; walk(y -> p(y) && push!(out, y), x); out)
testnodes(p, root = ".") = [y for (_, t) in testfiles(root) for y in allnodes(t, p)]
iscall(x, name) = x isa Expr && x.head === :call && calls_name(x.args[1], name)
calls_name(f, name) = f === name || (f isa Expr && f.head === :. && f.args[end] isa QuoteNode && f.args[end].value === name)
names_(x, s) = has(x, y -> y === s || (y isa QuoteNode && y.value === s))
ismacro(x, m) = x isa Expr && x.head === :macrocall && x.args[1] === Symbol(m)
strings(x) = String[y for y in allnodes(x, y -> y isa String)]
istestmacro(x) = ismacro(x, "@test") || ismacro(x, "@test_throws")
# #117 deletes the tautological `isdefined` line, so it is in no count, before or after.
tautology(x) = has(x, y -> iscall(y, :isdefined) && y.args[end] == QuoteNode(:CapitalModel))
assertions(root) = length(testnodes(x -> istestmacro(x) && !tautology(x), root))
# A coarse floor: #116 removes exact duplicates, of which there are about 20.
keeps_assertions() = need(assertions(".") >= assertions(tree(BASE)) - 30,
  "too many assertions are gone: ", assertions("."), " now, ", assertions(tree(BASE)), " before")

# Comment lines of `file` in the current tree which BASE's copy does not have.
comments(path) = isfile(path) ? [strip(m.match) for l in eachline(path) for m in eachmatch(r"#.*$", l)] : []
function new_comments(file)
  old = Set(comments(joinpath(tree(BASE), file)))
  join([c for c in comments(file) if !(c in old)], "\n")
end

# Functions defined in src/ now and not at BASE.
new_functions() = setdiff(keys(defs("src")), keys(defs(joinpath(tree(BASE), "src"))))
called(x) = Set{Symbol}(f for y in allnodes(x, y -> y isa Expr && y.head === :call)
                          for f in (y.args[1] isa Symbol ? [y.args[1]] :
                                    y.args[1] isa Expr && y.args[1].head === :. && y.args[1].args[end] isa QuoteNode ?
                                    [y.args[1].args[end].value] : []))

function docstring(name)
  for f in files("src"), x in allnodes(parsed(f), isdoc)
    d = x.args[end]
    n = fname(d)
    n === name && return join(strings(x.args[end - 1]), " ")
  end
  fail("no docstring for ", name)
end

# Mutants of the scripts. A change to a script can only be seen by the testsets
# which run one, so those are run first, the rest left out: a failure there is a
# failure of the whole suite, and only if they pass is the whole suite run. The
# mutants are run a few at a time, each worker in its own copy.

# A copy of `root` whose tests leave out the testsets which run no script: each
# `include` of the tests is given a filter. Names marked are the script files and
# the top-level helpers and variables which mention scripts.
function scripts_only(root)
  names = basename.(files(joinpath(root, "scripts")))
  direct_(x) = x isa String && (occursin(r"\bscripts\b", x) || any(n -> occursin(n, x), names))
  top = Pair{Symbol, Any}[]
  function collect_(x)
    x isa Expr || return
    n = fname(x)
    if n !== nothing
      push!(top, n => x)
    elseif x.head === :(=) && x.args[1] isa Symbol
      push!(top, x.args[1] => x.args[2])
    elseif ismacro(x, "@testset")
      any(a -> a isa String && a == "CapitalModel", x.args) && foreach(collect_, x.args)
    else
      foreach(collect_, x.args)
    end
  end
  foreach(((_, t),) -> collect_(t), testfiles(root))
  marked = Set{Symbol}()
  while true
    more = [n for (n, d) in top if !(n in marked) && has(d, y -> direct_(y) || y in marked)]
    isempty(more) && break
    union!(marked, more)
  end
  d = joinpath(mktempdir(), "fast")
  cp(root, d)
  for f in files(joinpath(d, "test"))
    write(f, replace(read(f, String), r"\binclude\((?=\"|joinpath)" => "include(scripts_only_, "))
  end
  runtests = joinpath(d, "test", "runtests.jl")
  write(runtests, """
  const MARKED_ = $(repr(marked))
  const SCRIPTS_ = $(repr(names))
  mentions_(x) = x isa Symbol ? x in MARKED_ : x isa QuoteNode ? mentions_(x.value) :
    x isa String ? occursin(r"\\bscripts\\b", x) || any(n -> occursin(n, x), SCRIPTS_) :
    x isa Expr && any(mentions_, x.args)
  scripts_only_(x) = x isa Expr && x.head === :macrocall && x.args[1] === Symbol("@testset") && !mentions_(x) ? nothing : x
  """ * read(runtests, String))
  d
end

# A mutant: `script` is replaced by `text`, which runs the original, kept beside
# it as NAME_wrapped.jl. `effect(root)` returns why the change shows nothing, or
# nothing if it does show.
wrapped_name(script) = replace(script, ".jl" => "_wrapped.jl")
function caught(full, fast, script, text, effect, what)
  function replaced(root, f)
    p, orig = joinpath(root, "scripts", script), joinpath(root, "scripts", wrapped_name(script))
    original = read(p, String)
    write(orig, original)
    write(p, text)
    try
      f()
    finally
      write(p, original)
      rm(orig)
    end
  end
  why = replaced(fast, () -> effect(fast))
  why === nothing || return why
  failed(r) = r.status != 0 && occursin("Test Summary", r.out * r.err)
  replaced(fast, () -> failed(suite(fast))) && return nothing
  r = replaced(full, () -> suite(full))
  failed(r) ? nothing : r.status == 0 ? "the tests still pass when $what; a test must fail then" :
    "$what: the tests did not run\n" * tail_(r.out * r.err)
end

# Every mutant (script, text, effect, what) must be caught by the tests.
function script_mutants(root, mutants; workers = 4)
  fast = scripts_only(root)
  free = Channel{Tuple{String, String}}(workers)
  for _ in 1:workers
    d = mktempdir()
    cp(root, joinpath(d, "full"))
    cp(fast, joinpath(d, "fast"))
    put!(free, (joinpath(d, "full"), joinpath(d, "fast")))
  end
  stop = Ref(false)
  function job(m)
    full, fast_ = take!(free)
    try
      stop[] && return nothing
      why = if m === :unchanged
        r = suite(fast_)
        r.status == 0 ? nothing : "the tests do not pass before any change\n" * tail_(r.out * r.err)
      else
        caught(full, fast_, m...)
      end
      why === nothing || (stop[] = true)
      why
    finally
      put!(free, (full, fast_))
    end
  end
  found = asyncmap(job, Any[:unchanged; mutants]; ntasks = workers)
  i = findfirst(!isnothing, found)
  i === nothing || fail(found[i])
end

# A mutant which changes what a run of `script` gives, however the script is
# written: it runs the original in a process of its own, which dies with the
# wrapper (a test which times out leaves no orphan), and `code` changes the
# status `s`, output `o` or messages `e`, seeing the arguments `a`. A run with
# `args` must show the change, or the failure of the tests would say nothing.
function run_mutant(script, code, args, what)
  orig = wrapped_name(script)
  text = """
  let a = ARGS
    out_, err_ = IOBuffer(), IOBuffer()
    cmd = `setpriv --pdeathsig KILL \$(Base.julia_cmd()) --project=\$(Base.active_project()) --threads=\$(Threads.nthreads()) \$(joinpath(@__DIR__, "$orig")) \$a`
    r = run(pipeline(ignorestatus(cmd); stdout = out_, stderr = err_))
    s, o, e = r.exitcode, String(take!(out_)), String(take!(err_))
    $code
    print(o)
    print(stderr, e)
    exit(s)
  end
  """
  function effect(root)
    go(f) = (r = jl(root, joinpath(root, "scripts", f), args...); (r.status, r.out, r.err))
    go(script) != go(orig) ? nothing : "$what: the wrapper changes nothing"
  end
  (script, text, effect, what)
end
