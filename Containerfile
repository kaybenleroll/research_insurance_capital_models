FROM docker.io/rocker/r-ver:4.6.1
RUN install2.r --error --skipinstalled --ncpus -1 tidyverse furrr testthat
