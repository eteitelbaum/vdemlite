#!/usr/bin/env Rscript
# Build the small mirror sample shipped with the package (inst/extdata/mirror-sample/).
#
# Usage (from the package root, after build.R):
#   Rscript data-raw/mirror/sample.R v16
#
# The sample has the mirror's exact layout (versions.json, manifest.json with checksums,
# the four tables, indicator files) but only a few countries and indicators, so tests,
# examples and the vignette can run without the network:
#   options(vdemlite.mirror = system.file("extdata", "mirror-sample", package = "vdemlite"))

library(nanoparquet)

args <- commandArgs(trailingOnly = TRUE)
version <- if (length(args) >= 1) args[[1]] else "v16"
src <- file.path("data-raw/mirror/build", version)
out_root <- "inst/extdata/mirror-sample"
out <- file.path(out_root, version)

# Chosen to cover the cases the package handles: the five high-level indices (a
# group); a main index and its components; every version of an expert-coded variable (main, _osp, _ord, _mean);
# a categorized index; a multiple-selection question; a text indicator.
# Countries: four current ones, plus Eritrea and Somalia (old last values for election
# variables) and East Germany (no longer exists), for `latest`.
tags <- c("v2x_polyarchy", "v2x_libdem", "v2x_partipdem", "v2x_delibdem", "v2x_egaldem",
          "v2xel_frefair", "v2elfrfair", "v2elfrfair_osp", "v2elfrfair_ord", "v2elfrfair_mean",
          "e_v2x_polyarchy_3C", "v2exnamhos")
questions <- "v2elsnlfc"
countries <- c("SWE", "USA", "IND", "VEN", "ERI", "SOM", "DDR")

manifest <- jsonlite::read_json(file.path(src, "manifest.json"), simplifyVector = FALSE)
codebook <- read_parquet(file.path(src, "codebook.parquet"))
countries_tbl <- read_parquet(file.path(src, "countries.parquet"))

keep_tags <- codebook$tag[codebook$tag %in% tags | codebook$question %in% questions]
missing <- setdiff(c(tags, questions), c(codebook$tag, codebook$question))
if (length(missing)) stop("not in ", version, ": ", paste(missing, collapse = ", "))
ids <- countries_tbl$country_id[countries_tbl$country_text_id %in% countries]

unlink(out_root, recursive = TRUE)
dir.create(out, recursive = TRUE)

entry <- function(path, extra = list()) {
  p <- file.path(out, path)
  c(list(path = path), extra, list(
    bytes = file.size(p),
    md5 = unname(tools::md5sum(p)),
    sha256 = unname(cli::hash_file_sha256(p))
  ))
}

# Indicator files: same files, only the sample countries
files <- list()
for (f in manifest$files) {
  if (!any(unlist(f$indicators) %in% keep_tags)) next
  x <- read_parquet(file.path(src, f$path))
  x <- x[x$country_id %in% ids, , drop = FALSE]
  dir.create(dirname(file.path(out, f$path)), recursive = TRUE, showWarnings = FALSE)
  write_parquet(x, file.path(out, f$path))
  files[[length(files) + 1]] <- entry(f$path, list(
    file = f$file, indicators = I(unlist(f$indicators)), rows = nrow(x)
  ))
  files[[length(files)]] <- files[[length(files)]][c("file", "path", "indicators", "rows",
                                                     "bytes", "md5", "sha256")]
}

# Tables, cut to the sample
cb <- codebook[codebook$tag %in% keep_tags, , drop = FALSE]
groups <- read_parquet(file.path(src, "groups.parquet"))
groups <- groups[groups$tag %in% c(keep_tags, questions), , drop = FALSE]
cy <- read_parquet(file.path(src, "country_years.parquet"))
tables <- list(
  codebook = cb,
  groups = groups,
  countries = countries_tbl[countries_tbl$country_id %in% ids, , drop = FALSE],
  country_years = cy[cy$country_id %in% ids, , drop = FALSE]
)
for (name in names(tables)) write_parquet(tables[[name]], file.path(out, paste0(name, ".parquet")))

sample_manifest <- manifest
sample_manifest$description <- paste(
  "Sample of the vdemlite mirror for tests and examples:", length(ids), "countries and",
  nrow(cb), "indicators. Not for analysis."
)
sample_manifest$counts <- list(
  country_years = nrow(tables$country_years), countries = length(ids),
  indicators = nrow(cb), files = length(files)
)
sample_manifest$tables <- lapply(setNames(names(tables), names(tables)),
                                 function(name) entry(paste0(name, ".parquet")))
sample_manifest$files <- files
jsonlite::write_json(sample_manifest, file.path(out, "manifest.json"),
                     auto_unbox = TRUE, pretty = TRUE, null = "null", digits = NA)
versions <- jsonlite::read_json(file.path("data-raw/mirror/build", "versions.json"))$versions
versions <- Filter(function(v) v$version == version, versions)
versions[[1]]$manifest_md5 <- unname(tools::md5sum(file.path(out, "manifest.json")))
jsonlite::write_json(list(latest = version, versions = versions),
                     file.path(out_root, "versions.json"), auto_unbox = TRUE, pretty = TRUE)

total <- sum(file.size(list.files(out_root, recursive = TRUE, full.names = TRUE)))
cat("Sample:", length(files), "files,", nrow(cb), "indicators,", length(ids), "countries,",
    round(total / 1024), "KB in", out_root, "\n")
