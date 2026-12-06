#!/usr/bin/env Rscript
# How much more searchdem() finds with the descriptions (GitHub #12): for everyday search
# terms, the variables found by tag and name alone, and with the descriptions. For the
# working paper and JOSS paper.
#
# Usage (from the package root):
#   Rscript data-raw/descriptions/search-gain.R          # the Hugging Face mirror, latest version
#   Rscript data-raw/descriptions/search-gain.R build    # the local build

suppressMessages(pkgload::load_all(quiet = TRUE))
if ("build" %in% commandArgs(trailingOnly = TRUE)) options(vdemlite.mirror = "data-raw/mirror/build")
options(vdemlite.cache = tempfile())
version <- resolve_version("latest")
cb <- mirror_table("codebook", version)
key <- row_key(cb, FALSE)
lab <- ifelse(is.na(cb$option_label), "", cb$option_label)
plain <- paste(cb$tag, cb$name, lab)
full <- paste(plain, cb$description)
qs <- c("protest", "coup", "torture", "vote buying", "fraud", "censorship", "journalist",
        "internet", "religio", "military", "police", "propaganda", "polariz", "women",
        "corrupt", "judges", "opposition", "term limit", "hate speech", "minorit")
out <- do.call(rbind, lapply(qs, function(q) {
  a <- unique(key[grepl(q, plain, ignore.case = TRUE)])
  b <- unique(key[grepl(q, full, ignore.case = TRUE)])
  data.frame(search = q, names_only = length(a), with_descriptions = length(b),
             examples_added = paste(head(cb$name[match(setdiff(b, a), key)], 3), collapse = "; "))
}))
options(width = 200)
print(out, right = FALSE)
cat(sprintf("\nV-Dem %s: %d variables. Found by name: %d; with descriptions: %d\n", version, length(unique(key)), sum(out$names_only), sum(out$with_descriptions)))
