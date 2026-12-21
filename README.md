# research_insurance_capital_models

Research into the construction and generation of capital models as used in
the general insurance industry: exploring the main modelling options and how
they work.

The work is done in R, following the tidyverse and furrr-style functional and
parallel idioms where practical.

## Status

Early stage. Expect extensive background research before any models appear.

## Testing

Tests use [testthat](https://testthat.r-lib.org/). From the repository root,
run:

```sh
Rscript -e 'testthat::test_dir("tests/testthat", stop_on_failure = TRUE)'
```

## Licence

MIT. See [LICENSE](LICENSE).
