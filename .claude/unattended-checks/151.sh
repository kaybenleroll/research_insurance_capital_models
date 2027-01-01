set -e
# #151: comment only. The header of test/testsets.jl (above the first @testset) must say why the file
# is not split, using the words "split" and "include order".
h=$(sed -n '/^@testset/q; /^#/p' test/testsets.jl | sed 's/^# *//' | tr '\n' ' ')
case $h in *split*) ;; *) echo "CHECK FAILED: no header comment says why the file is not split"; exit 1;; esac
case $h in *'include order'*) ;; *) echo "CHECK FAILED: the header comment does not give the reason"; exit 1;; esac
[ "$(cd test && echo *.jl)" = "helpers.jl runtests.jl testsets.jl" ] || { echo "CHECK FAILED: test files changed"; exit 1; }
