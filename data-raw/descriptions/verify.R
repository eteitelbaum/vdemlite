#!/usr/bin/env Rscript
# Check every description against its full codebook entry with a second model (GitHub
# #12): a different model from the one that drafted them (draft.R), so it isn't grading
# its own work. It answers OK, or PROBLEM with a reason; the flagged ones are read by
# hand.
#
# Usage (from the package root, after draft.R and check.R):
#   Rscript data-raw/descriptions/verify.R trial   # 3 entries and 2 planted errors, nothing saved
#   Rscript data-raw/descriptions/verify.R
#   Rscript data-raw/descriptions/verify.R flagged # after draft.R revise: recheck those flagged
#
# Writes verify.csv (tag, verdict, reason), the record of the check, and
# verify-planted.csv, how it did on the planted errors. Through the Batch
# API, like draft.R; rerun to collect an unfinished batch. Needs ellmer, data.table,
# vdemdata at the latest release's version, and ANTHROPIC_API_KEY.

library(data.table)

root <- "data-raw/descriptions"
model <- "claude-sonnet-5-5"
source(file.path(root, "entry.R"))

d <- read_csv(file.path(root, "descriptions.csv"))
cb <- as.data.table(vdemdata::codebook)
d <- d[cb, on = "tag", nomatch = NULL]
# Planted errors, to measure how many the check catches: 5 descriptions with the
# direction reversed, and 5 given another variable's description. Scored separately.
set.seed(5)
flip <- d[grepl("higher means (more|less|greater) ", description)][sample(.N, 5)]
flip[, description := sub("higher means (more|greater) ", "higher means LESS ",
                          sub("higher means less ", "higher means MORE ", description))]
flip[, description := sub("higher means LESS ", "higher means less ",
                          sub("higher means MORE ", "higher means more ", description))]
swap <- d[sample(.N, 10)]
swap <- swap[1:5][, description := swap$description[6:10]]
planted <- rbind(flip[, planted := "reversed"], swap[, planted := "other variable"])
d <- rbind(d[, planted := NA_character_], planted)

trial <- "trial" %in% commandArgs(trailingOnly = TRUE)
# After draft.R revise: check again only those flagged last time, at once
recheck <- "flagged" %in% commandArgs(trailingOnly = TRUE)
if (recheck) {
  prev <- read_csv(file.path(root, "verify.csv"))
  d <- d[is.na(planted) & tag %in% prev[verdict == "PROBLEM", tag]]
}
if (trial) d <- rbind(d[tag %in% c("v2mecenefm", "v2elvotbuy", "v2x_libdem")], planted[c(1, 6)])
message(nrow(d), " descriptions to check with ", model)

system_prompt <- "
You check short descriptions of variables in the V-Dem (Varieties of Democracy) dataset
against the variable's entry in the V-Dem Codebook. Each description is one sentence
written for people searching for a variable.

Flag a description only if it is wrong or misleading:
- The direction is wrong: it says what higher values mean, and the scale or responses
  say the opposite.
- It gets the substance wrong: states something the entry contradicts or doesn't
  support, describes a different concept, or names the wrong components of an index.
- It leaves out something without which a user would likely misuse the variable (for
  example, that it covers only one chamber, or only in-practice and not de jure).

Don't flag style, wording, length, or detail that a one-sentence summary reasonably
leaves out. For an index on a 0-1 scale from low to high, higher means more of what
the index is named for, unless the entry says otherwise.

Reply with one line: either OK, or PROBLEM: followed by a short reason.
"

chat <- ellmer::chat_anthropic(system_prompt = system_prompt, model = model, echo = "none",
                               params = ellmer::params(reasoning_effort = "medium"))
prompts <- lapply(seq_len(nrow(d)), function(i) {
  paste0(prompt_for(d[i]), "\n\nDescription to check: ", d$description[i])
})
chats <- if (trial || recheck) ellmer::parallel_chat(chat, prompts) else
  ellmer::batch_chat(chat, prompts, path = file.path(root, "verify-batch.json"))

reply <- vapply(chats, function(ch) {
  if (!inherits(ch, "Chat")) return(NA_character_)
  t <- ch$last_turn()
  if (is.null(t)) return(NA_character_)
  # The verdict is the last line (the model sometimes reasons first)
  lines <- trimws(strsplit(t@text, "\n")[[1]])
  lines <- lines[nzchar(lines)]
  verdict <- grep("^(\\*\\*)?(OK|PROBLEM)", lines, value = TRUE)
  gsub("\\*\\*", "", if (length(verdict)) verdict[[length(verdict)]] else paste(lines, collapse = " "))
}, "")
tokens <- do.call(rbind, lapply(chats[vapply(chats, inherits, TRUE, "Chat")],
                                function(ch) ch$get_tokens()))
message("Tokens used: ", sum(tokens$input), " input, ", sum(tokens$output), " output")

if (trial) {
  print(data.table(tag = d$tag, planted = d$planted, reply = reply))
  quit(save = "no")
}

verdict <- ifelse(grepl("^OK\\b", reply), "OK",
                  ifelse(grepl("^PROBLEM", reply), "PROBLEM", "UNCLEAR"))
verdict[is.na(reply)] <- "UNCLEAR"
res <- data.table(tag = d$tag, planted = d$planted, description = d$description,
                  verdict = verdict, reason = trimws(sub("^(OK|PROBLEM)\\s*:?\\s*", "", reply)))
if (recheck) {
  print(res[, .(tag, verdict, reason)])
  prev <- prev[!tag %in% res$tag]
  out <- rbind(prev, res[, .(tag, verdict, reason)])
  setorder(out, tag)
  fwrite(out, file.path(root, "verify.csv"))
  message("Rechecked ", nrow(res), ": OK ", res[verdict == "OK", .N], "; PROBLEM ",
          res[verdict == "PROBLEM", .N])
  quit(save = "no")
}
caught <- res[!is.na(planted)]
message("Planted errors caught: ", caught[verdict == "PROBLEM", .N], " of ", nrow(caught),
        " (reversed ", caught[planted == "reversed" & verdict == "PROBLEM", .N], "/5, other variable ",
        caught[planted == "other variable" & verdict == "PROBLEM", .N], "/5)")
fwrite(caught, file.path(root, "verify-planted.csv"))
out <- res[is.na(planted), .(tag, verdict, reason)]
setorder(out, tag)
fwrite(out, file.path(root, "verify.csv"))
message("Real descriptions: OK ", out[verdict == "OK", .N], "; PROBLEM ", out[verdict == "PROBLEM", .N],
        "; unclear or failed ", out[verdict == "UNCLEAR", .N])
