set -e
# #146: tests only. New testset title the builder must use:
#   "load_assumptions on malformed TOML throws a ParserError naming the file"
# Every former type-only case keeps an assertion of its own which compares the message (==,
# @test_throws ArgumentError("..."), occursin): do not fold the cases of a loop into one assertion.
julia -e "$(cat <<'JL'
# No test may check only the exception type.
walk(f, x) = (f(x); x isa Expr && foreach(a -> walk(f, a), x.args))
for p in filter(endswith(".jl"), readdir("test"; join = true))
  walk(Meta.parseall(read(p, String))) do x
    x isa Expr && x.head === :macrocall && x.args[1] === Symbol("@test_throws") || return
    a = [y for y in x.args[2:end] if !(y isa LineNumberNode)]
    a[1] in (:ArgumentError, :Exception, :Any) && error("CHECK FAILED: ", p, " checks only the type: ", a[2])
  end
end
JL
)"
# What must stay in src/ for the two switches below: the SPOIL edit rewrites every call written `ArgumentError(`
# and adds a line after `module CapitalModel`; the TOMLMUT override needs the method
# load_assumptions(path::AbstractString; bytes = nothing).
. .claude/unattended-checks/audit_spoil.sh
. .claude/unattended-checks/audit_load.sh
julia --project=. --threads=4 -e "$(cat <<'JL'
const SCRIPTS = false
include_string(Main, read(".claude/unattended-checks/audit_run.jl", String))
# TOMLMUT spoils one branch's parse error ("type file", "path bytes", ...): an override of
# load_assumptions which calls the method it replaces.
const W = Base.get_world_counter()
@eval CapitalModel function load_assumptions(path::AbstractString; bytes = nothing)
  try
    Base.invoke_in_world($W, load_assumptions, path; bytes)
  catch e
    e isa TOML.ParserError || rethrow()
    m, b = get(ENV, "TOMLMUT", ""), bytes === nothing ? "file" : "bytes"
    m == "type $b" && error(sprint(showerror, e))
    m == "path $b" && (e.filepath = nothing)
    rethrow()
  end
end
# Per testset of c8c3ed2 with a type-only check: with every message spoilt, at least as many
# assertions must fail as when its own c8c3ed2 text compares each of those cases' messages.
typed(x) = x isa Expr && x.head === :macrocall && x.args[1] === Symbol("@test_throws") && :ArgumentError in x.args
has(x) = typed(x) || x isa Expr && any(has, x.args)
cmp(x) = typed(x) ? :(@test refusal(() -> $(x.args[end])) != "SPOILT") : x isa Expr ? Expr(x.head, map(cmp, x.args)...) : x
old = filter(x -> isset(x) && has(x), parsed("testsets.jl", read(`git -c 'safe.directory=*' show c8c3ed2:test/testsets.jl`, String)))
need(!isempty(old) && go(title.(old)...)[2] == 0, "those testsets fail")
ENV["SPOIL"] = ""
short = String[]
for x in old
  t = title(x)
  want, got = go(t; from = [cmp(x)])[2], go(t)[2]
  got >= want || push!(short, "$t: $got of $want")
end
need(isempty(short), "some cases check no message (one assertion per former case, do not fold loops): ", short)
delete!(ENV, "SPOIL")
t = "load_assumptions on malformed TOML throws a ParserError naming the file"
need(go(t)[2] == 0, "the malformed TOML testset fails")
for mut in ("type file", "type bytes", "path file", "path bytes")
  ENV["TOMLMUT"] = mut
  need(go(t)[2] >= 1, "the malformed TOML testset still passes with this spoilt (ParserError type, path in message): ", mut)
end
JL
)"
