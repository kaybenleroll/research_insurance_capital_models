# research_insurance_capital_models

Research into the construction and generation of capital models as used in
the general insurance industry: exploring the main modelling options and how
they work.

The work is done in Julia, as a package called `CapitalModel` (`Project.toml`,
with the exact versions pinned in `Manifest.toml`). The code lives in `src/`
and the tests in `test/`.

## Status

Early stage. Expect extensive background research before any models appear.

## Running

Everything runs in a container. You need [just](https://just.systems/) and
[podman](https://podman.io/). From the repository root:

```sh
just build                 # build the project image
just test                  # run the tests in the image
just run path/to/file.jl   # run a Julia script in the image
```

To use another engine, set `CONTAINER_ENGINE`, for example
`CONTAINER_ENGINE=docker just test`.

Tests use Julia's standard `Test` library and run with `Pkg.test()`.
Scripts run with `--threads=auto`, and receive the current commit as
`CODE_VERSION` and the image name as `IMAGE`. Write script output under
`out/`, which git ignores.

## Licence

MIT. See [LICENSE](LICENSE).
