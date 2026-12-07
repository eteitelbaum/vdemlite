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
#' By default each variable is one row, with its other forms (see "Indicators and
#' groups" in [fetchdem()]) listed in `forms`; `forms = TRUE` lists each form as its own
#' row. A multiple-selection question is one row under the question's name, which
#' `fetchdem()` also accepts. For an index, `group` names the group that fetches it with
#' all its components (`NA` for other indicators).
#'
#' `description` says in a sentence what the variable measures and what higher values
#' mean. The descriptions were written for vdemlite: drafted with an AI model, Claude,
#' and checked against the V-Dem Codebook by a second model and by hand ([how they
#' were made](https://github.com/eteitelbaum/vdemlite/blob/main/data-raw/descriptions/README.md)).
#' They summarize the codebook rather than quote it, so see the codebook for the exact
#' question wording and response scale.
#'
#' `section` is the section of the V-Dem Codebook the variable is listed in, such as
#' "The media" or "Elections"; filter on it to browse a topic, for example in
#' `View(searchdem())`. All V-Dem's indices are in "Indices".
#'
#' `scale_min` and `scale_max` are the lowest and highest values the row's tag can take,
#' from the codebook's scale (not from the data, which may never reach the ends): 0 and 1
#' for most indices, 0 and 4 for an answer scale with five categories. They're `NA` where
#' there's no fixed range: counts, percentages, years, nominal codes and text, and the
#' main tag of an expert-coded variable (`v2mecenefm`), which is the measurement model's
#' estimate on an open-ended scale. Its other forms have a range: list them with
#' `forms = TRUE` (`v2mecenefm_osp`, the estimate on the original scale, runs from 0 to
#' 4).
#'
#' For an interactive table you can sort and filter, use `View(searchdem())` in
#' RStudio or Positron; in an HTML document, `DT::datatable(searchdem())` (needs the DT
#' package).
#'
#' @param pattern Text to search for, a group name, or `NULL` (the default) for all
#'   indicators.
#' @param forms If `TRUE`, list every form of a variable (`_osp`, `_ord`, `_mean`,
#'   ...) and every option of a multiple-selection question as its own row, with its
#'   own range.
#' @param versions Deprecated: the old name of `forms`.
#' @param version V-Dem version: `"latest"` (the default) or a specific version;
#'   three versions are currently available: `"v14"`, `"v15"` and `"v16"` (V-Dem's
#'   March 2024, 2025 and 2026 releases).
#' @return A data frame (printed as a tibble if the tibble package is loaded) with
#'   `tag`, `name`, `description`, `section`, `forms` (or `form`, with `forms = TRUE`),
#'   `group`, `scale_min`, `scale_max`, the first and last year with data, and the number
#'   of countries with data. Mirror versions built before a column was added have it as
#'   `NA`.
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
#' # Browse a topic: the codebook's section on the media
#' media <- searchdem()
#' media[media$section %in% "The media", ]
#'
#' # Every form of the free and fair elections variable, each with its range
#' searchdem("v2elfrfair", forms = TRUE)
#' @export
searchdem <- function(pattern = NULL, forms = FALSE, version = "latest", versions) {
  if (!missing(versions)) {
    warning("`versions` is now called `forms`: use searchdem(forms = ", versions, ").",
            call. = FALSE)
    forms <- versions
  }
  if (!is.null(pattern) && (!is.character(pattern) || length(pattern) != 1 || is.na(pattern))) {
    stop("`pattern` must be one piece of text, such as \"corruption\".", call. = FALSE)
  }
  if (!is.logical(forms) || length(forms) != 1 || is.na(forms)) {
    stop("`forms` must be TRUE or FALSE.", call. = FALSE)
  }
  version <- resolve_version(version)
  cb <- mirror_table("codebook", version)
  groups <- mirror_table("groups", version)
  key <- row_key(cb, forms)
  rows <- codebook_rows(cb, key, forms)
  # The group that fetches an index with its components, next to the index
  group <- paste0(rows$tag, "_all")
  at <- match(if (forms) "form" else "forms", names(rows))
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

# The row each codebook entry belongs to: its own tag (forms = TRUE), or its main
# variable (_osp, _ord, _mean, _mode, and e_..._3C/4C/5C) or question (options).
row_key <- function(cb, forms) {
  if (forms) return(cb$tag)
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

form_order <- c("osp", "ord", "mean", "mode")

# A codebook column the mirror may not have (versions built before it was added): NA
# where it's missing, so the result always has the same columns.
cb_col <- function(cb, col, i = seq_len(nrow(cb)), na = NA_character_) {
  if (is.null(cb[[col]])) rep(na, length(i)) else cb[[col]][i]
}

codebook_rows <- function(cb, key, forms) {
  if (forms) {
    name <- ifelse(cb$kind == "option", paste0(cb$name, ": ", cb$option_label), cb$name)
    return(new_df(list(
      tag = cb$tag, name = name, description = cb_col(cb, "description"),
      section = cb_col(cb, "section"), form = cb$kind,
      scale_min = cb_col(cb, "scale_min", na = NA_real_),
      scale_max = cb_col(cb, "scale_max", na = NA_real_),
      first_year = cb$first_year, last_year = cb$last_year, countries = cb$n_countries
    )))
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
    paste(l[order(match(l, form_order), l)], collapse = ", ")
  }, "", USE.NAMES = FALSE)
  pick <- ifelse(is.na(own), first, own)
  span <- function(x, f) as.vector(tapply(x, key, f)[keys])
  new_df(list(
    tag = keys, name = cb$name[pick], description = cb_col(cb, "description", pick),
    section = cb_col(cb, "section", pick), forms = listed,
    scale_min = cb_col(cb, "scale_min", pick, NA_real_),
    scale_max = cb_col(cb, "scale_max", pick, NA_real_),
    first_year = ifelse(is.na(own), span(cb$first_year, min), cb$first_year[pick]),
    last_year = ifelse(is.na(own), span(cb$last_year, max), cb$last_year[pick]),
    countries = ifelse(is.na(own), span(cb$n_countries, max), cb$n_countries[pick])
  ))
}
