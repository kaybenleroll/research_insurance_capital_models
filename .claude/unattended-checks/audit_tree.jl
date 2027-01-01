# Code now and at c8c3ed2, comments and docstrings aside.
strip_(x) = x
strip_(e::Expr) = e.head === :macrocall && e.args[1] === GlobalRef(Core, Symbol("@doc")) ? strip_(e.args[end]) :
  Expr(e.head, (strip_(a) for a in e.args if !(a isa LineNumberNode))...)
tree(s) = strip_(Meta.parseall(s))
now_(f) = tree(read(f, String))
base(f) = tree(read(`git -c 'safe.directory=*' show c8c3ed2:$f`, String))
need(c, why...) = c || error("CHECK FAILED: ", why...)
