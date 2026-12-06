#!/usr/bin/env Rscript
# Run each vdemlite function against each version in the mirror. The package tests use
# only a small v16 sample, so run this after building, publishing or fixing a version.
#
# Usage (from the package root):
#   Rscript data-raw/mirror/check-versions.R              # Hugging Face mirror, every version
#   Rscript data-raw/mirror/check-versions.R v15          # one version
#   Rscript data-raw/mirror/check-versions.R build v15    # the local build, before uploading
#
# Uses the package code in this folder (pkgload::load_all()) and a temporary cache, so
# every file is downloaded afresh: a few MB per version.

suppressMessages(pkgload::load_all(quiet = TRUE))

args <- commandArgs(trailingOnly = TRUE)
if (length(args) && args[[1]] == "build") {
  options(vdemlite.mirror = "data-raw/mirror/build")
  args <- args[-1]
}
cache <- tempfile("vdemlite-check-")
options(vdemlite.cache = cache)
versions <- if (length(args)) args else mirror_versions()$versions$version

for (v in versions) {
  check <- function(ok, what) if (!isTRUE(ok)) stop(v, ": ", what, call. = FALSE)
  quiet <- function(x) suppressMessages(x)
  last <- max(mirror_table("countries", v)$last_year)

  # Renaming, a multiple-selection question, a name and a region, bounds, SD, region
  a <- quiet(fetchdem(c(libdem = "v2x_libdem", "v2elsnlfc"),
                      countries = c("Sweden", "Sub-Saharan Africa"), start_year = 2015,
                      hilo = TRUE, sd = TRUE, region = TRUE, version = v))
  check(all(c("libdem", "libdem_codelow", "libdem_codehigh", "libdem_sd", "region") %in% names(a)),
        "fetchdem(): renamed columns, bounds, SD or region missing")
  check(any(grepl("^v2elsnlfc_[0-9]+$", names(a))), "fetchdem(): question options missing")
  check("Sweden" %in% a$country_name && length(unique(a$country_name)) > 40,
        "fetchdem(): countries by name and region")
  check(max(a$year) == last && nlevels(a$region) == 6 && !anyNA(a$region),
        "fetchdem(): years or regions")
  check(!anyNA(a$libdem), "fetchdem(): missing liberal democracy values")

  # Groups, long format, latest, min_coders
  for (g in c("high_level", "mid_level", "lower_level", "other_indices", "civic space",
              "v2x_libdem_all", "v2x_regime_all")) {
    x <- quiet(fetchdem(g, countries = "IND", start_year = last - 1, version = v))
    check(ncol(x) > 4 && nrow(x) == 2, paste0('fetchdem("', g, '")'))
  }
  check(ncol(quiet(fetchdem("high_level", countries = "IND", start_year = last, version = v))) == 9,
        "high_level isn't the five democracy indices")
  b <- quiet(fetchdem("v2x_regime_all", wide = FALSE, latest = 1, min_coders = 3, version = v))
  check(all(c("indicator", "value") %in% names(b)) && nrow(b) > 1000,
        "fetchdem(): group in long format with latest and min_coders")

  # Searching and summarizing
  check(nrow(quiet(searchdem("corrupt", version = v))) > 5, "searchdem(text)")
  check(nrow(quiet(searchdem("v2x_liberal_all", version = v))) > 20, "searchdem(group)")
  check(nrow(quiet(searchdem(versions = TRUE, version = v))) > 1800, "searchdem(versions = TRUE)")
  check(nrow(quiet(country_search("korea", version = v))) == 2, "country_search()")
  check(nrow(quiet(country_search(version = v))) > 180, "country_search(): all countries")
  s <- quiet(summarizedem("v2x_polyarchy", countries = c("BRA", "IND"), start_year = 2000,
                          version = v))
  check(nrow(s) == 3 && all(s$years[-1] == last - 1999), "summarizedem()")

  cat("OK:", v, "\n")
}
unlink(cache, recursive = TRUE)
