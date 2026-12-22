engine := env_var_or_default("CONTAINER_ENGINE", "podman")
image := "insurance-capital-models"

# Build the project image
build:
  {{engine}} build -t {{image}} -f Containerfile .

# Run the tests in the image
test: build
  {{engine}} run --rm -v "$PWD:/work" -w /work {{image}} Rscript -e 'testthat::test_dir("tests/testthat", stop_on_failure = TRUE)'

# Run an R script from the repository in the image
run script *args: build
  {{engine}} run --rm -v "$PWD:/work" -w /work {{image}} Rscript {{script}} {{args}}
