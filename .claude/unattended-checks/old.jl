# Proves: nothing itself; extracts commit 85fba91, the code to compare with.
# Names the builder must use: none.
const OLD = mktempdir()
run(pipeline(`git archive 85fba91 Project.toml Manifest.toml src scripts data test`, `tar -x -C $OLD`))
run(pipeline(`$(Base.julia_cmd()) --project=$OLD -e "using Pkg; Pkg.instantiate()"`, stdout = devnull))
