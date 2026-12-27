# Proves: CapitalModel.jl is at most 200 lines, the code is in commented files under src/, outputs unchanged.
# Names the builder must use: none.
include("ast.jl")
include("old.jl")
main = "src/CapitalModel.jl"
n = countlines(main)
n <= 200 || error("#78: src/CapitalModel.jl still has ", n, " lines (at most 200)")
fs = readdir("src")
all(f -> isfile(joinpath("src", f)) && endswith(f, ".jl"), fs) || error("#78: src must hold flat .jl files")
length(fs) >= 5 || error("#78: expected CapitalModel.jl, Reserving.jl and at least three new files, found ", fs)
text = read(main, String)
for f in fs
  f == "CapitalModel.jl" && continue
  occursin("include(\"" * f * "\")", text) || error("#78: CapitalModel.jl does not include ", f)
  startswith(readline(joinpath("src", f)), "#") || error("#78: ", f, " does not start with a comment naming its concern")
end
for m in eachmatch(r"src/\w+\.jl", read("README.md", String))
  isfile(m.match) || error("#78: README names a missing file ", m.match)
end
using CapitalModel
O = Module(:O)
Base.include(O, joinpath(OLD, "src", "CapitalModel.jl"))
names(CapitalModel) == Base.invokelatest(names, Base.invokelatest(getglobal, O, :CapitalModel)) || error("#78: the exported names changed")
include("same.jl")
