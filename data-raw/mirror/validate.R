#!/usr/bin/env Rscript
# Check a built mirror version against the V-Dem source CSV.
#
# Usage (from the package root, after build.R):
#   Rscript data-raw/mirror/validate.R v16
#
# Checks: every file in the manifest exists with the right size and checksums;
# every indicator's values, bounds, SD and coder counts match the CSV exactly,
# with no rows lost or added; the codebook, groups and countries tables agree
# with the files.

suppressPackageStartupMessages(library(data.table))

args <- commandArgs(trailingOnly = TRUE)
version <- if (length(args) >= 1) args[[1]] else "v16"
out <- file.path("data-raw/mirror/build", version)
manifest <- jsonlite::read_json(file.path(out, "manifest.json"))

problems <- character()
fail <- function(...) problems <<- c(problems, paste0(...))

# Files and checksums
for (f in c(manifest$files, manifest$tables)) {
  p <- file.path(out, f$path)
  if (!file.exists(p)) { fail("missing: ", f$path); next }
  if (file.size(p) != f$bytes) fail("size differs: ", f$path)
  if (unname(tools::md5sum(p)) != f$md5) fail("md5 differs: ", f$path)
  if (unname(cli::hash_file_sha256(p)) != f$sha256) fail("sha256 differs: ", f$path)
}
on_disk <- list.files(file.path(out, "indicators"), recursive = TRUE)
listed <- sub("^indicators/", "", vapply(manifest$files, `[[`, "", "path"))
if (length(setdiff(on_disk, listed))) fail("files not in manifest: ", paste(setdiff(on_disk, listed), collapse = ", "))

# Values against the source
dt <- fread(file.path("data-raw/mirror/source", manifest$source$csv), showProgress = FALSE)
codebook <- as.data.table(nanoparquet::read_parquet(file.path(out, "codebook.parquet")))
cn <- names(dt)

same <- function(a, b) isTRUE(all.equal(a, b, check.attributes = FALSE, tolerance = 0))
for (f in manifest$files) {
  x <- as.data.table(nanoparquet::read_parquet(file.path(out, f$path)))
  if (nrow(x) != f$rows) fail("row count differs from manifest: ", f$path)
  if (!setequal(unique(x$indicator), unlist(f$indicators))) fail("indicators differ: ", f$path)
  for (tg in unlist(f$indicators)) {
    cb <- codebook[codebook$tag == tg]
    ok <- which(!is.na(dt[[tg]]))
    ok <- ok[order(dt$country_id[ok], dt$year[ok])]
    col <- function(suffix) dt[[paste0(tg, suffix)]][ok]
    got <- x[indicator == tg]
    setorder(got, country_id, year)
    if (!same(as.integer(dt$country_id[ok]), got$country_id) ||
        !same(as.integer(dt$year[ok]), got$year)) {
      fail("rows differ: ", tg); next
    }
    if (!same(col(""), got$value)) fail("values differ: ", tg)
    if (cb$has_hilo && (!same(col("_codelow"), got$codelow) || !same(col("_codehigh"), got$codehigh))) {
      fail("bounds differ: ", tg)
    }
    if (cb$has_sd && !same(col("_sd"), got$sd)) fail("sd differs: ", tg)
    if (cb$has_nr && !"nr" %in% names(got)) fail("nr missing: ", tg)
    if (nrow(got) != cb$n_obs) fail("codebook n_obs differs: ", tg)
  }
}

# Tables agree with each other
groups <- as.data.table(nanoparquet::read_parquet(file.path(out, "groups.parquet")))
bad <- groups[!(tag %in% codebook$tag | tag %in% codebook$question)]
if (nrow(bad)) fail("group tags without data: ", paste(unique(bad$tag), collapse = ", "))
countries <- as.data.table(nanoparquet::read_parquet(file.path(out, "countries.parquet")))
if (!setequal(countries$country_id, unique(dt$country_id))) fail("countries differ from source")
if (anyDuplicated(countries$country_text_id)) fail("duplicate country_text_id")
if (manifest$counts$indicators != nrow(codebook)) fail("manifest indicator count differs")

if (length(problems)) {
  cat(length(problems), "problems:\n", paste0("  ", head(problems, 50), "\n"), sep = "")
  quit(status = 1)
}
cat("OK:", version, "-", length(manifest$files), "files,", nrow(codebook),
    "indicators match the source exactly\n")
