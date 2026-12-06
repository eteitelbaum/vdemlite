# A codebook entry as text, for the model: used by draft.R (to write a description) and
# verify.R (to check one), so both see the same fields.

vartypes <- c(
  "A" = "factual, coded by V-Dem's research assistants from sources",
  "A*" = "factual, coded by V-Dem's research assistants and checked by country experts",
  "A,C" = "factual and expert-coded",
  "B" = "factual, coded by country experts",
  "C" = "expert-coded: several country experts rate it; a measurement model combines their ratings",
  "D" = "an index computed from other V-Dem variables",
  "E" = "from another source"
)

field <- function(label, x, max = 2500) {
  if (is.na(x) || !nzchar(trimws(x))) return(NULL)
  x <- trimws(gsub("\\s+", " ", x))
  if (nchar(x) > max) x <- paste0(substr(x, 1, max), " [...]")
  paste0(label, ": ", x)
}

prompt_for <- function(e) {
  paste(c(
    field("Tag", e$tag),
    field("Name", e$name),
    field("Type", vartypes[e$vartype]),
    field("Question", e$question),
    field("Clarification", e$clarification),
    field("Responses", e$responses),
    field("Scale", e$scale),
    field("How it is computed or combined", e$crosscoder_aggregation),
    field("Notes", e$notes, max = 800)
  ), collapse = "\n")
}

# read.csv, not fread: this data.table version leaves the CSV's escaped quotes ("")
# doubled in the text it reads, so each rewrite would double them again
read_csv <- function(f) data.table::as.data.table(read.csv(f, encoding = "UTF-8", colClasses = "character",
                                                             na.strings = character()))
