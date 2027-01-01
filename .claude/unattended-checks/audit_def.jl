function def(t, name)
  head(s) = s isa Expr && s.head in (:where, :(::)) ? head(s.args[1]) : s
  for x in t.args
    x = x isa Expr && x.head === :const ? x.args[1] : x
    x isa Expr && x.head in (:function, :(=)) || continue
    s = head(x.args[1])
    (s isa Expr && s.head === :call ? s.args[1] : s) === name && return x
  end
  error("no definition of ", name)
end
