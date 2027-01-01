# The comment block directly above the line starting with `first_`, as one line.
function above(f, first_)
  ls = readlines(f)
  i = findfirst(startswith(first_), ls)
  i === nothing && error("no line starting ", first_)
  j = something(findprev(!startswith("#"), ls, i - 1), 0)
  join((strip(lstrip(l, '#')) for l in ls[(j + 1):(i - 1)]), " ")
end
