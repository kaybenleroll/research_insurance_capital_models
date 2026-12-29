FROM docker.io/library/julia:1.13.5@sha256:5bf17f4ddabeb003c4b0405137052fe203daac400cf7b8591f3a4a700936343e
ENV JULIA_DEPOT_PATH=/opt/julia-depot:
WORKDIR /opt/project
COPY Project.toml Manifest.toml ./
COPY src ./src
RUN julia --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.precompile()'
