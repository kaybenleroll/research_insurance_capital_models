FROM docker.io/library/julia:1.13.5
ENV JULIA_DEPOT_PATH=/opt/julia-depot:
WORKDIR /opt/project
COPY Project.toml Manifest.toml ./
COPY src ./src
RUN julia --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.precompile()'
