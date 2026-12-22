engine := env_var_or_default("CONTAINER_ENGINE", "podman")
image := "insurance-capital-models"

# Build the project image
build:
  {{engine}} build -t {{image}} -f Containerfile .
