#' Search V-Dem indicators
#'
#' Finds V-Dem indicators by tag, name or description, or lists the indicators in a
#' group. Give the tags it finds to [fetchdem()].
#'
#' `searchdem()` reads its argument the way [fetchdem()] does:
#'
#' * A group name, such as `"high_level"` or `"v2x_civlib_all"` (an index and its
#'   components), or a multiple-selection question such as `"v2elsnlfc"`: the
#'   indicators `fetchdem()` would fetch for it. Every group is listed in
#'   [indicator_groups].
#' * Anything else: a search of tags, names and descriptions, ignoring case. It can be
#'   a regular expression, such as `"corrupt|bribe"`.
#' * Nothing: every indicator.
#'
#' By default each variable is one row, with its other versions (see "Indicators and
#' groups" in [fetchdem()]) listed in `versions`. A multiple-selection question is one
#' row under the question's name, which `fetchdem()` also accepts. For an index,
#' `group` names the group that fetches it with all its components (`NA` for other
#' indicators).
#'
#' `description` says in a sentence what the variable measures and what higher values
#' mean. The descriptions were written for vdemlite: drafted with an AI model, Claude, and
#' checked against the V-Dem Codebook by a second model and by hand ([how they were
#' made](https://github.com/eteitelbaum/vdemlite/blob/main/data-raw/descriptions/README.md)). They summarize the codebook rather than quote it, so see the codebook
#' for the exact question wording and response scale.
#'
#' For an interactive table you can sort and filter, use `View(searchdem())` in
#' RStudio or Positron; in an HTML document, `DT::datatable(searchdem())` (needs the DT
#' package).
#'
#' @param pattern Text to search for, a group name, or `NULL` (the default) for all
#'   indicators.
#' @param versions If `TRUE`, list every version of a variable (`_osp`, `_ord`,
#'   `_mean`, ...) and every option of a multiple-selection question as its own row.
#' @param version V-Dem version: `"latest"` (the default) or a specific version;
#'   three versions are currently available: `"v14"`, `"v15"` and `"v16"` (V-Dem's
#'   March 2024, 2025 and 2026 releases).
#' @return A data frame (printed as a tibble if the tibble package is loaded) with
#'   `tag`, `name`, `description`, `versions` (or `version`, with `versions = TRUE`), `group`, the
#'   first and last year with data, and the number of countries with data.
#' @examplesIf interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")
#' # Everything about corruption
#' searchdem("corrupt")
#'
#' # Search by concept: descriptions use plain words, not only V-Dem's own
#' searchdem("vote buying")
#'
#' # Civil liberties: the index, and in `group`, the group with its components
#' searchdem("civil liberties")
#'
#' # The civil liberties index and its components
#' searchdem("v2x_civlib_all")
#'
#' # Fetch what you found
#' fetchdem(searchdem("bribe")$tag, start_year = 2000)
#'
#' # Every version of the free and fair elections variable
#' searchdem("v2elfrfair", versions = TRUE)
#' @export
searchdem <- function(pattern = NULL, versions = FALSE, version = "latest") {
  if (!is.null(pattern) && (!is.character(pattern) || length(pattern) != 1 || is.na(pattern))) {
    stop("`pattern` must be one piece of text, such as \"corruption\".", call. = FALSE)
  }
  if (!is.logical(versions) || length(versions) != 1 || is.na(versions)) {
    stop("`versions` must be TRUE or FALSE.", call. = FALSE)
  }
  version <- resolve_version(version)
  cb <- mirror_table("codebook", version)
  groups <- mirror_table("groups", version)
  key <- row_key(cb, versions)
  rows <- codebook_rows(cb, key, versions)
  # The group that fetches an index with its components, next to the index
  group <- paste0(rows$tag, "_all")
  at <- match(if (versions) "version" else "versions", names(rows))
  rows <- new_df(c(rows[seq_len(at)], list(group = ifelse(group %in% groups$group, group, NA)),
                   rows[-seq_len(at)]))

  if (is.null(pattern)) return(as_tbl(rows))
  term <- trimws(pattern)
  if (gsub(" +", "_", term) %in% groups$group || term %in% cb$question) {
    tags <- expand_indicators(term, version)
    out <- rows(rows, match(unique(key[match(tags, cb$tag)]), rows$tag))
  } else {
    desc <- if (is.null(cb$description)) "" else ifelse(is.na(cb$description), "", cb$description)
    text <- paste(cb$tag, cb$name, ifelse(is.na(cb$option_label), "", cb$option_label), desc)
    plain <- function(e) grepl(tolower(term), tolower(text), fixed = TRUE)
    hit <- tryCatch(grepl(term, text, ignore.case = TRUE), error = plain, warning = plain)
    out <- rows(rows, rows$tag %in% key[hit])
    if (term %in% cb$tag && paste0(term, "_all") %in% groups$group) {
      message(sprintf('For the index and its components, use searchdem("%s_all").', term))
    }
  }
  if (!nrow(out)) message(sprintf('Nothing in V-Dem %s matches "%s".', version, pattern))
  as_tbl(out)
}

# The row each codebook entry belongs to: its own tag (versions = TRUE), or its main
# variable (_osp, _ord, _mean, _mode, and e_..._3C/4C/5C) or question (options).
row_key <- function(cb, versions) {
  if (versions) return(cb$tag)
  key <- cb$tag
  v <- cb$kind %in% c("osp", "ord", "mean", "mode")
  key[v] <- cb$cb_tag[v]
  cat <- cb$kind == "categorized"
  key[cat] <- sub("^e_", "", sub("_[0-9]+C$", "", cb$tag[cat]))
  opt <- cb$kind == "option"
  key[opt] <- cb$question[opt]
  orphan <- !opt & !key %in% cb$tag  # no main variable to go with: its own row
  key[orphan] <- cb$tag[orphan]
  key
}

version_order <- c("osp", "ord", "mean", "mode")

# The description column, if the mirror has one (versions built before it was added
# don't): a list to splice into the result's columns.
description <- function(cb, i = TRUE) {
  if (is.null(cb$description)) list() else list(description = cb$description[i])
}

codebook_rows <- function(cb, key, versions) {
  if (versions) {
    name <- ifelse(cb$kind == "option", paste0(cb$name, ": ", cb$option_label), cb$name)
    return(new_df(c(list(tag = cb$tag, name = name), description(cb),
                    list(version = cb$kind, first_year = cb$first_year,
                         last_year = cb$last_year, countries = cb$n_countries))))
  }
  keys <- sort(unique(key))
  own <- match(keys, cb$tag)          # the main variable's own entry; NA for questions
  first <- match(keys, key)           # for questions: the first option
  other <- cb$tag != key              # versions and options
  label <- ifelse(cb$kind == "categorized", sub(".*_", "", cb$tag), cb$kind)
  listed <- vapply(keys, function(k) {
    if (is.na(own[match(k, keys)])) return(sprintf("%d options", sum(key == k)))
    l <- label[other & key == k]
    if (!length(l)) return(NA_character_)
    paste(l[order(match(l, version_order), l)], collapse = ", ")
  }, "", USE.NAMES = FALSE)
  pick <- ifelse(is.na(own), first, own)
  span <- function(x, f) as.vector(tapply(x, key, f)[keys])
  new_df(c(list(tag = keys, name = cb$name[pick]), description(cb, pick),
           list(
    versions = listed,
    first_year = ifelse(is.na(own), span(cb$first_year, min), cb$first_year[pick]),
    last_year = ifelse(is.na(own), span(cb$last_year, max), cb$last_year[pick]),
    countries = ifelse(is.na(own), span(cb$n_countries, max), cb$n_countries[pick])
  )))
}
