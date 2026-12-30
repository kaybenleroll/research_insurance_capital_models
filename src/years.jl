# Simulated years of loss: the `Years` type, and reading data files (the line
# and cell readers that src/Reserving.jl also uses, and `read_years`).

"""
    Years(classes, gross, net)

Simulated years of loss. Rows are simulated years and columns are classes.
`gross` holds losses before reinsurance and `net` holds losses after it.
The arguments are converted to `Vector{String}` and `Matrix{Float64}`.
Throws an `ArgumentError` if `gross` and `net` differ in size, or if the
number of class names differs from the number of columns, so a `Years` value
is consistent when it is built. The fields are not copied, so do not resize
them in place afterwards.
"""
struct Years
  classes::Vector{String}
  gross::Matrix{Float64}
  net::Matrix{Float64}
  function Years(classes::AbstractVector, gross::AbstractMatrix, net::AbstractMatrix)
    size(gross) == size(net) ||
      throw(ArgumentError("gross is $(size(gross)) but net is $(size(net))"))
    length(classes) == size(gross, 2) ||
      throw(ArgumentError("$(length(classes)) class names for $(size(gross, 2)) columns"))
    new(classes, gross, net)
  end
end

# The lines of the file at `path` that hold data, each with its line number in
# the file (counting from 1, blank and comment lines included) and stripped of
# surrounding space. Empty lines are dropped, and with `comments`, lines
# starting with `#` too. With `bytes`, the lines are those of `bytes` and `path`
# only names the file.
function data_lines(path::AbstractString; comments::Bool = false,
                    bytes::Union{Nothing, AbstractVector{UInt8}} = nothing)
  out = Tuple{Int, String}[]
  for (n, l) in enumerate(eachline(bytes === nothing ? path : IOBuffer(bytes)))
    s = strip(l)
    (isempty(s) || (comments && startswith(s, "#"))) || push!(out, (n, String(s)))
  end
  out
end

# The number in one field of a data file. Throws an `ArgumentError` naming the
# file, its line, the column (counted from 1) with its header name, and the text.
function parse_cell(::Type{T}, path::AbstractString, line::Integer, column::Integer,
                    name::AbstractString, text::AbstractString) where {T <: Real}
  v = tryparse(T, text)
  v === nothing || return v
  what = T <: Integer ? "a whole number" : "a number"
  throw(ArgumentError("$path: line $line, column $column ($name): \"$text\" is not $what"))
end

# A loss in one cell of a years file, as parse_cell reads it, but refusing NaN,
# Inf and -Inf, which would flow into VaR, TVaR and the allocation. The error
# names the file, the line, the column (counted from 1) with its header name,
# and the text. Negative values are allowed.
function finite_cell(path::AbstractString, line::Integer, column::Integer,
                     name::AbstractString, text::AbstractString)::Float64
  v = parse_cell(Float64, path, line, column, name, text)
  isfinite(v) ||
    throw(ArgumentError("$path: line $line, column $column ($name): \"$text\" is not a finite number"))
  v
end

"""
    read_years(path) -> Years

Read a table with the header `year,<class>_gross,<class>_net,...` and one row
per simulated year. Class names may contain underscores. The `year` column is
read past and not stored. Quoted fields are not supported. Throws an
`ArgumentError` naming the file if a class name is repeated, and naming the
file, line and column if a cell is `NaN`, `Inf` or `-Inf`. Negative losses are
read as they are (`market_reserves` is negative when yields rise).
"""
function read_years(path::AbstractString)::Years
  lines = data_lines(path)
  isempty(lines) && throw(ArgumentError("$path is empty"))
  header = strip.(split(lines[1][2], ','))
  nf = length(header)
  (header[1] == "year" && isodd(nf) && nf >= 3) ||
    throw(ArgumentError("$path: line $(lines[1][1]): header must be year followed by <class>_gross, <class>_net pairs"))
  nc = (nf - 1) ÷ 2
  classes = String[]
  for j in 1:nc
    g, n = header[2j], header[2j + 1]
    (endswith(g, "_gross") && endswith(n, "_net")) ||
      throw(ArgumentError("$path: columns $(2j) and $(2j + 1) must end in _gross and _net"))
    cg, cn = chopsuffix(g, "_gross"), chopsuffix(n, "_net")
    (cg == cn && !isempty(cg)) ||
      throw(ArgumentError("$path: columns $(2j) and $(2j + 1) must name the same class"))
    push!(classes, String(cg))
  end
  allunique(classes) ||
    throw(ArgumentError("$path: class names must differ, got $(join(classes, ", "))"))
  nr = length(lines) - 1
  gross = Matrix{Float64}(undef, nr, nc)
  net = Matrix{Float64}(undef, nr, nc)
  for i in 1:nr
    ln, l = lines[i + 1]
    f = strip.(split(l, ','))
    length(f) == nf ||
      throw(ArgumentError("$path: line $ln has $(length(f)) fields, expected $nf"))
    for j in 1:nc
      gross[i, j] = finite_cell(path, ln, 2j, header[2j], f[2j])
      net[i, j] = finite_cell(path, ln, 2j + 1, header[2j + 1], f[2j + 1])
    end
  end
  Years(classes, gross, net)
end
