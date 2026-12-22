# research_insurance_capital_models

Research into the construction and generation of capital models as used in
the general insurance industry: exploring the main modelling options and how
they work.

The work is done in R, following the tidyverse and furrr-style functional and
parallel idioms where practical.

## Status

Early stage. Expect extensive background research before any models appear.

## Running

Everything runs in a container. You need [just](https://just.systems/) and
[podman](https://podman.io/). From the repository root:

```sh
just build               # build the project image
just test                # run the tests in the image
just run path/to/file.R  # run an R script in the image
```

To use another engine, set `CONTAINER_ENGINE`, for example
`CONTAINER_ENGINE=docker just test`.

Tests use [testthat](https://testthat.r-lib.org/).

## Licence

MIT. See [LICENSE](LICENSE).
