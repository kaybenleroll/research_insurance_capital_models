engine := env_var_or_default("CONTAINER_ENGINE", "podman")
image := "insurance-capital-models"
# Volume that keeps the code `just run` compiles from one run to the next
depot := image + "-depot"

# Build the project image
build:
  {{engine}} build -t {{image}} -f Containerfile .

# Run the tests in the image
test: build
  {{engine}} run --rm -v "$PWD:/work" -w /work {{image}} julia --project=. --threads=4 -e 'using Pkg; Pkg.test()'

# Run a Julia script from the repository in the image
run script *args: build
  {{engine}} run --rm -v "$PWD:/work" -w /work -v {{depot}}:/depot -e JULIA_DEPOT_PATH=/depot:/opt/julia-depot: -e CODE_VERSION="$(git rev-parse HEAD 2>/dev/null || echo unknown)" -e IMAGE={{image}} {{image}} julia --project=. --threads=auto {{script}} {{args}}
