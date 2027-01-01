# One static marker per issue #138-#151, none stricter than that issue's check.
fail() { echo "GOAL NOT MET: $*"; exit 1; }
has() { grep -qiE "$1" $2 || fail "$3"; }
no() { ! cat $2 | grep -qE "$1" || fail "$3"; }
has 'of the header must' 'src/*.jl' '#138'
has 'no rates below the header' 'src/*.jl' '#139'
no 'real_within\(v, (-1, 1|0\.1, Inf|1, Inf)' src/assumptions.jl '#140'
[ "$(grep -c 'need at least one value' src/measures.jl)" = 1 ] || fail '#141'
has '#.*compare_links' src/precompile.jl '#142'
has '^#.*\bstays\b' src/Reserving.jl '#143'
has '^#.*\bstays\b' scripts/run_model.jl '#144'
has '#.*asin\(0\.25\)' 'test/*.jl' '#145'
no '@test_throws ArgumentError ' 'test/*.jl' '#146'
has 'some columns without scatter' test/testsets.jl '#147'
no '\.>= 0\) > 0\.98' 'test/*.jl' '#148'
no 'enumerate\(off\.classes\)|only\(filter\(|b\.entries\[|^ *col\(' test/testsets.jl '#149'
[ "$(cat test/*.jl | grep -c '"--table", "--years", "10"')" = 1 ] || fail '#150'
case $(sed -n '/^@testset/q; /^#/p' test/testsets.jl | sed 's/^# *//' | tr '\n' ' ') in *'include order'*) ;; *) fail '#151';; esac
