# Read the table of contents of V-Dem's codebook: one row per variable listed, with the
# part and section it's listed under. Used by build.R to give each codebook entry a
# `section` (GitHub #17), named as in sections.csv. Needs poppler's `pdftotext`.
#
# The table of contents runs from "Table of Contents" to the Bibliography (or, in v14,
# Appendix A). Its lines are:
#   parts      "3 V-Dem Indicators                         61"
#   sections   "  3.1 Elections . . . . . . . . . . . . .  61"
#   variables  "     3.1.2.1  Suffrage (A) (v2asuffrage) . . . 62", the tag in brackets before
#              the dots and page number; a long name wraps, leaving the tag on the next line
# In Party Systems (part 6) each variable is a section of its own ("6.1 Party-System
# Democracy Index (D) (v2xpas_democracy) . . ."): those take the part's name as section.
# Other bracketed words at the end of a line ("Head of State (HOS)") are read as tags too;
# they match no codebook entry, so the build ignores them.

read_codebook_toc <- function(pdf) {
  txt <- gsub("\f", "", system2("pdftotext", c("-layout", shQuote(pdf), "-"), stdout = TRUE),
              fixed = TRUE)
  start <- grep("^Table of Contents\\s*$", txt)[1]
  end <- grep("^[0-9]+ +(Bibliography|Appendix A)", txt)
  end <- end[end > start][1]
  if (is.na(start) || is.na(end)) stop("Can't find the table of contents in ", basename(pdf))
  part <- part_name <- section_no <- heading <- NA_character_
  rows <- list()
  for (l in txt[start:end]) {
    m <- regmatches(l, regexec("^ {0,2}([0-9]{1,2}) +([A-Z].*?) {2,}[0-9]+ *$", l, perl = TRUE))[[1]]
    if (length(m)) {
      part <- m[2]; part_name <- m[3]; section_no <- heading <- NA_character_
      next
    }
    m <- regmatches(l, regexec("^ {1,4}([0-9]{1,2})\\.([0-9]{1,2}) +([A-Z][^.]*?) *(\\. )+[ .]*[0-9]+ *$",
                               l, perl = TRUE))[[1]]
    if (length(m)) {
      section_no <- paste0(m[2], ".", m[3]); heading <- trimws(m[4])
      if (!grepl("\\([a-z][a-z0-9_]*\\)$", heading)) next  # else a variable (part 6)
    }
    m <- regmatches(l, regexec("\\(([A-Za-z][A-Za-z0-9_]*)\\) *(\\. )*\\.? *[0-9]+ *$", l, perl = TRUE))[[1]]
    if (length(m)) {
      rows[[length(rows) + 1L]] <- data.frame(part = part, part_name = part_name,
                                              section_no = section_no, heading = heading, tag = m[2])
    }
  }
  toc <- do.call(rbind, rows)
  p6 <- toc$part == "6"
  toc$section_no[p6] <- "6"
  toc$heading[p6] <- toc$part_name[p6]
  toc
}

# The section of each codebook entry (`tags`), from the version's table of contents and
# the names in sections.csv: a row with a heading names that section of the part; a row
# without one names every other section of the part. Stops on a tag the table of contents
# doesn't list, a tag listed twice, or a part or heading sections.csv doesn't know.
codebook_sections <- function(tags, toc, labels) {
  toc <- toc[toc$tag %in% tags, ]
  missing <- setdiff(tags, toc$tag)
  if (length(missing)) {
    stop("Codebook entries not in the codebook's table of contents: ", paste(missing, collapse = ", "))
  }
  dup <- unique(toc$tag[duplicated(toc$tag)])
  if (length(dup)) stop("Listed twice in the codebook's table of contents: ", paste(dup, collapse = ", "))
  by_heading <- labels[labels$heading != "", ]
  by_part <- labels[labels$heading == "", ]
  sec <- by_heading$section[match(paste(toc$part_name, toc$heading),
                                  paste(by_heading$part_name, by_heading$heading))]
  sec[is.na(sec)] <- by_part$section[match(toc$part_name[is.na(sec)], by_part$part_name)]
  unknown <- unique(paste0(toc$part_name, " > ", toc$section_no, " ", toc$heading)[is.na(sec)])
  if (length(unknown)) {
    stop("Codebook sections not in sections.csv: ", paste(unknown, collapse = "; "))
  }
  sec[match(tags, toc$tag)]
}
