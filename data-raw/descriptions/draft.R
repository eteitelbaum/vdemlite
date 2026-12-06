#!/usr/bin/env Rscript
# Draft a one-sentence description of every V-Dem codebook entry in the mirror, in our
# own words, with Claude (GitHub #12). The descriptions go into the mirror's
# codebook.parquet (build.R) and are searched and shown by searchdem().
#
# Usage (from the package root, after building the mirror versions with build.R):
#   Rscript data-raw/descriptions/draft.R trial   # 15 varied entries, answered at once
#   Rscript data-raw/descriptions/draft.R         # every entry still without a description,
#                                                 # through the Batch API (cheaper; may take
#                                                 # up to a few hours; rerun to collect)
#   Rscript data-raw/descriptions/check.R         # then check them
#   Rscript data-raw/descriptions/verify.R        # and check them against the codebook
#   Rscript data-raw/descriptions/draft.R revise  # redraft those verify.R flagged, with its
#                                                 # reasons (then verify.R flagged)
#
# descriptions.csv is the record: entries that already have a description are never
# redrafted, so edits made by hand stay. To redraft one, delete its row.
#
# Needs ellmer (0.4 or later), data.table, nanoparquet, vdemdata at the latest release's version (its
# codebook is the source), and an Anthropic API key in ANTHROPIC_API_KEY.

library(data.table)

root <- "data-raw/descriptions"
source(file.path(root, "entry.R"))  # prompt_for(), read_csv()
csv <- file.path(root, "descriptions.csv")
model <- "claude-opus-5-5"
args <- commandArgs(trailingOnly = TRUE)
trial <- "trial" %in% args
revise <- "revise" %in% args

# Codebook entries the mirror uses, in any version built
built <- list.files("data-raw/mirror/build", pattern = "^codebook.parquet$", recursive = TRUE,
                    full.names = TRUE)
if (!length(built)) stop("Build the mirror first (data-raw/mirror/build.R).")
used <- unique(unlist(lapply(built, function(f) nanoparquet::read_parquet(f)$cb_tag)))
cb <- as.data.table(vdemdata::codebook)
missing_cb <- setdiff(used, cb$tag)
if (length(missing_cb)) {
  stop("Not in vdemdata ", packageVersion("vdemdata"), "'s codebook: ",
       paste(missing_cb, collapse = ", "), ". Use the latest release's vdemdata.")
}
cb <- cb[tag %in% used]

done <- if (file.exists(csv)) read_csv(csv) else
  data.table(tag = character(), name = character(), description = character(),
             reviewed = character())
todo <- cb[!tag %in% done$tag]
if (revise) {
  flagged <- read_csv(file.path(root, "verify.csv"))[verdict == "PROBLEM"]
  todo <- cb[tag %in% flagged$tag]
  todo[, previous := done$description[match(tag, done$tag)]]
  todo[, reason := flagged$reason[match(tag, flagged$tag)]]
}
if (trial) {
  # The test sample's entries (inst/extdata/mirror-sample), plus expert-coded variables
  # where higher means less of the thing named (censorship, vote buying), another index
  # and categorized index, and a count
  pick <- c("v2x_polyarchy", "v2x_libdem", "v2x_partipdem", "v2x_delibdem", "v2x_egaldem",
            "v2xel_frefair", "v2elfrfair", "e_v2x_polyarchy", "v2exnamhos", "v2elsnlfc",
            "v2mecenefm", "v2elvotbuy", "v2xcl_rol", "e_v2x_civlib", "v2lgbicam")
  todo <- todo[tag %in% pick]
}
if (!nrow(todo)) {
  message("Every entry has a description: nothing to draft.")
  quit(save = "no")
}
message(nrow(todo), " entries to draft with ", model)

system_prompt <- "
You write short descriptions of variables in the V-Dem (Varieties of Democracy) dataset,
for people searching for the right variable, often with an AI assistant. You are given a
variable's entry in the V-Dem Codebook. Write one sentence that says what the variable
measures, in plain words someone might search with.

Rules:
- At most 25 words; one sentence.
- Use your own words. Don't copy sentences or phrases from the codebook entry: no run of
  six or more words from it. Short terms of art (\"free and fair\", \"head of state\") are fine.
- For numeric scales (interval, ordinal, 0-1 indices), say which direction is higher,
  ending with \"; higher means ...\" when it isn't obvious. Check the response scale: in
  many expert-coded variables the low end is the worst case (for example, routine
  censorship), so higher means less of what the name mentions.
- If the response scale isn't ordered (higher isn't simply more or less of one thing: a
  nominal code, or categories such as \"banned, favors government, unlimited, fairly
  regulated\"), don't write \"higher means\"; say briefly what the main codes mean.
- For indices, name the main things the index combines, as the entry gives them; if the
  entry doesn't list them, describe what the index measures instead of guessing.
- For categorized versions of an index (\"ordinal\"), say it is the index grouped into
  categories.
- For yes/no, count, date and text variables, say what the value is (for example, \"Name of
  the head of state\").
- For a multiple-selection question, describe the question; its answer options are
  separate yes/no variables.
- No tag names, no \"This variable\", no mention of V-Dem's methods unless it is what the
  variable is about.

Reply with the sentence only.

Examples of the style (made-up variables):
- \"How freely opposition parties can campaign without harassment or bans; higher means fewer restrictions.\"
- \"Share of seats in the lower chamber held by women.\"
- \"Index of judicial independence combining court autonomy, compliance with rulings and appointment rules; higher means more independent courts.\"
"

# Plain text, not ellmer's structured output: for model names it doesn't know, ellmer
# 0.4 asks for structured output with a forced tool call, which Claude Opus 5.5 refuses.
chat <- ellmer::chat_anthropic(system_prompt = system_prompt, model = model, echo = "none")
prompts <- lapply(split(todo, seq_len(nrow(todo))), function(e) {
  if (!revise) return(prompt_for(e))
  paste0(prompt_for(e), "\n\nAn earlier description was: ", e$previous,
         "\nA reviewer checking it against the codebook entry said: ", e$reason,
         "\nWrite a corrected description, if the reviewer is right.")
})

if (trial || revise) {
  chats <- ellmer::parallel_chat(chat, prompts)
} else {
  batch <- file.path(root, "batch.json")  # resumes an unfinished batch; not tracked by git
  chats <- ellmer::batch_chat(chat, prompts, path = batch)
}
text <- vapply(chats, function(ch) {
  if (!inherits(ch, "Chat")) return(NA_character_)  # a request that failed
  t <- ch$last_turn()
  if (is.null(t)) NA_character_ else trimws(gsub("\\s+", " ", t@text))
}, "")
tokens <- do.call(rbind, lapply(chats[vapply(chats, inherits, TRUE, "Chat")],
                                function(ch) ch$get_tokens()))
message("Tokens used: ", sum(tokens$input), " input, ", sum(tokens$output), " output",
        " (output includes the model's reasoning)")

new <- data.table(tag = todo$tag, name = todo$name, description = text, reviewed = "")
failed <- new[is.na(description) | !nzchar(description), tag]
if (length(failed)) message("No description for ", length(failed), ": ",
                            paste(failed, collapse = ", "), " (run again to retry)")
new <- new[!tag %in% failed]
if (revise) {
  print(data.table(tag = new$tag, before = done$description[match(new$tag, done$tag)],
                   after = new$description))
  done <- done[!tag %in% new$tag]
}
out <- rbind(done, new)
setorder(out, tag)
fwrite(out, csv)
message("Wrote ", nrow(new), " descriptions to ", csv, " (", nrow(out), " in all)")
if (trial) print(new[, .(tag, description)])
