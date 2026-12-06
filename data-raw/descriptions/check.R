#!/usr/bin/env Rscript
# Check the drafted descriptions (GitHub #12), after draft.R:
#   Rscript data-raw/descriptions/check.R
#
# Automatic checks (the script stops if any fails):
#   - every codebook entry the mirror uses has a description
#   - at most 30 words (the instructions ask for 25)
#   - no run of 8 or more words copied from the entry's codebook text (its name aside)
# For reading by hand, it writes review.csv (not tracked by git): every index and a
# random 50 of the rest, with the codebook's scale and the two ends of its response
# scale beside the description, to check the direction ("higher means ..."). Mark the
# ones read in descriptions.csv's `reviewed` column.

library(data.table)

root <- "data-raw/descriptions"
source(file.path(root, "entry.R"))
d <- read_csv(file.path(root, "descriptions.csv"))
built <- list.files("data-raw/mirror/build", pattern = "^codebook.parquet$", recursive = TRUE,
                    full.names = TRUE)
used <- unique(unlist(lapply(built, function(f) nanoparquet::read_parquet(f)$cb_tag)))
cb <- as.data.table(vdemdata::codebook)[tag %in% used]
d <- d[cb, on = "tag", nomatch = NULL]
problems <- character()

# Every entry described
missing <- setdiff(used, d[nzchar(description), tag])
if (length(missing)) {
  problems <- c(problems, sprintf("%d entries without a description: %s", length(missing),
                                  paste(head(missing, 20), collapse = ", ")))
}

# Length
words <- function(x) {
  w <- strsplit(tolower(gsub("[^[:alnum:][:space:]-]", " ", x)), "\\s+")
  lapply(w, function(v) v[nzchar(v)])
}
d[, n_words := lengths(words(description))]
long <- d[n_words > 30]
if (nrow(long)) {
  problems <- c(problems, sprintf("%d descriptions over 30 words: %s", nrow(long),
                                  paste(long$tag, collapse = ", ")))
}

# Runs of 8 or more words copied from the codebook entry
ngrams <- function(w, n = 8) {
  if (length(w) < n) return(character())
  vapply(seq_len(length(w) - n + 1), function(i) paste(w[i:(i + n - 1)], collapse = " "), "")
}
# The variable's name isn't counted: using it is fine, and it's what people search for
source_text <- d[, paste(question, clarification, responses, scale, notes,
                         crosscoder_aggregation)]
copied <- mapply(function(desc, src) {
  hit <- intersect(ngrams(words(desc)[[1]]), ngrams(words(src)[[1]]))
  if (length(hit)) hit[[1]] else NA_character_
}, d$description, source_text, USE.NAMES = FALSE)
d[, copied := copied]
if (any(!is.na(copied))) {
  problems <- c(problems, sprintf("%d descriptions repeat 8 or more words of the codebook: %s",
                                  sum(!is.na(copied)),
                                  paste(d$tag[!is.na(copied)], collapse = ", ")))
}

cat(sprintf("%d descriptions; words: median %d, max %d\n", nrow(d), as.integer(median(d$n_words)),
            max(d$n_words)))
cat(sprintf("Saying which way is higher: %d of %d with an interval or ordinal scale\n",
            d[grepl("interval|ordinal", scale, ignore.case = TRUE) & grepl("higher", description), .N],
            d[grepl("interval|ordinal", scale, ignore.case = TRUE), .N]))
cat(sprintf("Reviewed by hand: %d\n", d[reviewed == "yes", .N]))

# For reading by hand: every index, plus a random 50 of the rest
ends <- function(r) {
  if (is.na(r) || !nzchar(r)) return(c(NA_character_, NA_character_))
  # "0: Text. 1: Text. ..." -> the first and last responses
  parts <- regmatches(r, gregexpr("[0-9]+:\\s*.*?(?=\\s+[0-9]+:|$)", r, perl = TRUE))[[1]]
  if (!length(parts)) return(c(NA_character_, NA_character_))
  trimws(c(parts[[1]], parts[[length(parts)]]))
}
set.seed(12)
rest <- d[vartype != "D", tag]
picked <- d[vartype == "D" | tag %in% sample(rest, min(50, length(rest)))]
e <- t(vapply(picked$responses, ends, character(2), USE.NAMES = FALSE))
review <- picked[, .(tag, name, description, scale, lowest = e[, 1], highest = e[, 2],
                     reviewed)]
fwrite(review, file.path(root, "review.csv"))
cat(sprintf("Wrote %s: %d to read by hand (%d indices)\n", file.path(root, "review.csv"),
            nrow(review), picked[vartype == "D", .N]))

if (any(!is.na(d$copied))) print(d[!is.na(copied), .(tag, copied)])
if (length(problems)) stop(paste(c("", problems), collapse = "\n"), call. = FALSE)
cat("Automatic checks passed.\n")
