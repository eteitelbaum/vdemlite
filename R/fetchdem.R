#' Fetch V-Dem indicators
#'
#' Downloads V-Dem indicators from the vdemlite mirror of the V-Dem Country-Year
#' dataset and returns them for the countries and years you ask for, one column per
#' indicator (or one row per value, with `wide = FALSE`). Each indicator is downloaded
#' once and kept on your computer, so asking again is fast and works offline; see
#' [cleardem()].
#'
#' @section Indicators and groups:
#' `indicators` takes V-Dem tags (`"v2x_polyarchy"`), named groups of indicators, or
#' both. Groups follow V-Dem's structure of indices:
#'
#' * `"high_level"`: the five high-level democracy indices (electoral, liberal,
#'   participatory, deliberative and egalitarian).
#' * `"mid_level"`, `"lower_level"`, `"indicator"`: every index or indicator at that
#'   level of the democracy indices (V-Dem's levels).
#' * `"other_indices"`: V-Dem's other indices, such as accountability, corruption and
#'   Regimes of the World.
#' * `"<index>_all"`, such as `"v2x_libdem_all"`: an index and every index and
#'   indicator that goes into it.
#' * Topics: `"civic_space"`, `"academic_space"`, `"citizen_engagement"`,
#'   `"legitimation"`, `"mass_mobilization"` (spaces work too: `"civic space"`), and
#'   from v16, `"indoctrination"` (V-Dem's indoctrination indices and their questions).
#' * A multiple-selection question, such as `"v2elsnlfc"`: all of its answer options
#'   (`v2elsnlfc_0`, `v2elsnlfc_1`, ...).
#'
#' Each version's groups follow its own *Structure of Aggregation*. Every group is
#' listed, with what it holds, in [indicator_groups]. [searchdem()] shows
#' an index's group in its `group` column, and `searchdem("<group>")` lists a group's
#' indicators.
#'
#' Expert-coded variables come in several versions, each its own tag: the measurement
#' model estimate (`v2elfrfair`), the estimate on the original scale
#' (`v2elfrfair_osp`), the most likely category (`v2elfrfair_ord`) and the average of
#' the coders' answers (`v2elfrfair_mean`). Third-party variables (V-Dem's "Others"
#' section, such as Freedom House or World Bank data) aren't in the mirror.
#'
#' @section Renaming:
#' Name an indicator to give its column that name:
#' `fetchdem(c(polyarchy = "v2x_polyarchy", "v2x_libdem"))` returns columns
#' `polyarchy` and `v2x_libdem`. Its bounds and standard deviation follow the new name
#' (`polyarchy_codelow`, `polyarchy_sd`), and with `wide = FALSE` the new name is in
#' the `indicator` column. Groups can't be renamed, since they hold several
#' indicators, and a new name can't be one the result already uses (such as `year`).
#'
#' @section Regions:
#' V-Dem's six politico-geographic regions (`e_regionpol_6C`), as in its Democracy
#' Reports. Give V-Dem's names in `countries`; the `region` column uses short labels,
#' which fit in a plot's legend (`countries` takes those too):
#'
#' | V-Dem's name | Label in the `region` column |
#' |---|---|
#' | Eastern Europe and Central Asia (with Mongolia and the German Democratic Republic) | E. Europe & C. Asia |
#' | Latin America and the Caribbean | Latin America |
#' | The Middle East and North Africa (with Israel and Turkiye) | MENA |
#' | Sub-Saharan Africa | Sub-Saharan Africa |
#' | Western Europe and North America (with Cyprus, Australia and New Zealand) | W. Europe & N. America |
#' | Asia and Pacific | Asia & Pacific |
#'
#' @section Uncertainty:
#' `hilo = TRUE` adds V-Dem's `codelow` and `codehigh`: the interval holding 68% of
#' the measurement model's posterior (70% for `_ord` versions), roughly plus or minus
#' one standard deviation. **They are not 95% confidence intervals.** For those, use
#' `sd = TRUE`, the posterior standard deviation.
#'
#' @section Number of coders:
#' `min_coders` keeps only values from at least that many expert coders. It applies
#' to expert-coded variables and all their versions; indices and other measures have no
#' coder count and are kept as they are. V-Dem advises against estimates from 3 or
#' fewer coders and recommends 5 or more, but that advice fits the contemporary data:
#' most historical values (before 1900) come from one coder, so `min_coders = 4` drops
#' nearly all of them.
#'
#' Election variables are coded in election years, and V-Dem repeats the value in the
#' years until the next election. Those years are judged by the coders of the election
#' the value comes from.
#'
#' @param indicators V-Dem tags, group names, or both (see "Indicators and groups").
#'   Search for them with [searchdem()]. Name a tag to rename its column (see
#'   "Renaming").
#' @param start_year,end_year First and last year. Default: all years with data
#'   (1789 to the most recent year).
#' @param countries Countries, by V-Dem's three-letter code (`country_text_id`, such as
#'   `"SWE"`) or name (`"Sweden"`), ignoring case. Find them with [country_search()].
#'   Regions work too, for all their countries (see "Regions"). Mix them as you like:
#'   `c("Sub-Saharan Africa", "FRA")`. Default: all countries.
#' @param wide If `TRUE` (the default), one row per country-year and one column per
#'   indicator. If `FALSE`, one row per country, year and indicator, with columns
#'   `indicator` and `value`. Text indicators (such as names of heads of state) can't
#'   share the `value` column with numbers: fetch them separately or use `wide = TRUE`.
#' @param region If `TRUE`, add a `region` column: the country's region (see
#'   "Regions"), as a factor with the six regions in V-Dem's order.
#' @param latest A number of years, such as `1`: for each country and indicator, only
#'   the most recent years with a value, within `start_year` and `end_year`. Countries'
#'   data end in different years (East Germany in 1990, for instance), so combine it
#'   with `start_year` to leave out old values: `start_year = 2015, latest = 1` gives
#'   each country's most recent value since 2015.
#' @param hilo If `TRUE`, add the lower and upper bounds `codelow` and `codehigh` (see
#'   "Uncertainty"), as `<tag>_codelow` and `<tag>_codehigh` in wide format.
#' @param sd If `TRUE`, add the posterior standard deviation, as `<tag>_sd` in wide
#'   format.
#' @param min_coders Keep only values from at least this many coders (see "Number of
#'   coders"). Default: all values.
#' @param version V-Dem version: `"latest"` (the default) or a specific version;
#'   three versions are currently available: `"v14"`, `"v15"` and `"v16"` (V-Dem's
#'   March 2024, 2025 and 2026 releases).
#' @return A data frame (printed as a tibble if the tibble package is loaded) with
#'   `country_name`, `country_text_id`, `country_id` (and `region`, if asked) and
#'   `year`, then the indicators.
#'   Country-years with no value for any requested indicator are left out.
#' @examplesIf interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")
#' # Electoral democracy index for all countries, 1980-2020
#' polyarchy <- fetchdem("v2x_polyarchy", start_year = 1980, end_year = 2020)
#'
#' # Electoral democracy and clean elections for the USA and Sweden, with bounds
#' fetchdem(c("v2x_polyarchy", "v2xel_frefair"), start_year = 2000,
#'          countries = c("USA", "Sweden"), hilo = TRUE)
#'
#' # All of Latin America, with each country's region
#' fetchdem("v2x_polyarchy", start_year = 2020,
#'          countries = "Latin America and the Caribbean", region = TRUE)
#'
#' # Shorter column names
#' fetchdem(c(polyarchy = "v2x_polyarchy", libdem = "v2x_libdem"),
#'          start_year = 2020, countries = "SWE")
#'
#' # The five main democracy indices, long format
#' dem <- fetchdem("high_level", wide = FALSE)
#'
#' # The liberal democracy index and its components for India
#' fetchdem("v2x_libdem_all", countries = "IND")
#'
#' # Each country's most recent free and fair elections score since 2015
#' fetchdem("v2elfrfair", start_year = 2015, latest = 1)
#'
#' # Only values from at least 5 coders
#' fetchdem("v2elfrfair", start_year = 2000, min_coders = 5)
#' @export
fetchdem <- function(indicators = NULL,
                     start_year = NULL,
                     end_year = NULL,
                     countries = NULL,
                     wide = TRUE,
                     region = FALSE,
                     latest = NULL,
                     hilo = FALSE,
                     sd = FALSE,
                     min_coders = NULL,
                     version = "latest") {
  check_year(start_year, "start_year")
  check_year(end_year, "end_year")
  if (!is.null(start_year) && !is.null(end_year) && start_year > end_year) {
    stop("`start_year` is after `end_year`.", call. = FALSE)
  }
  check_count(latest, "latest")
  check_count(min_coders, "min_coders")
  for (arg in c("wide", "region", "hilo", "sd")) {
    v <- get(arg)
    if (!is.logical(v) || length(v) != 1 || is.na(v)) {
      stop("`", arg, "` must be TRUE or FALSE.", call. = FALSE)
    }
  }
  if (!is.null(countries) && (!is.character(countries) || anyNA(countries))) {
    stop("`countries` must be V-Dem country codes or names, or regions, such as ",
         "c(\"USA\", \"Sweden\").", call. = FALSE)
  }

  version <- resolve_version(version)
  cb <- mirror_table("codebook", version)
  tags <- expand_indicators(indicators, version)
  info <- cb[match(tags, cb$tag), , drop = FALSE]
  labels <- indicator_labels(indicators, tags, cb, info, wide, region, hilo, sd)
  text <- info$value_type == "text"
  if (!wide && any(text) && !all(text)) {
    stop("Text indicators can't share the `value` column with numbers in long format: ",
         paste(tags[text], collapse = ", "), ".\n",
         "Fetch them in a separate call, or use `wide = TRUE`.", call. = FALSE)
  }

  ids <- if (!is.null(countries)) country_ids(countries, version)

  if (!is.null(min_coders) && any(!info$has_nr)) {
    message("`min_coders` applies only to expert-coded variables. No coder counts for ",
            name_list(tags[!info$has_nr]), ", so all their values are kept.")
  }
  if (hilo && any(!info$has_hilo)) {
    message("No `codelow`/`codehigh` for ", name_list(tags[!info$has_hilo]), ".")
  }
  if (sd && any(!info$has_sd)) {
    message("No `sd` for ", name_list(tags[!info$has_sd]), ".")
  }

  # Text and numeric values can't share a column, so they're fetched separately
  parts <- lapply(split(tags, factor(text, c(FALSE, TRUE))), function(t) {
    if (!length(t)) return(NULL)
    x <- mirror_indicators(t, version)
    if (!is.null(ids)) x <- rows(x, x$country_id %in% ids)
    if (!is.null(min_coders)) x <- rows(x, enough_coders(x, min_coders))
    if (!is.null(start_year)) x <- rows(x, x$year >= start_year)
    if (!is.null(end_year)) x <- rows(x, x$year <= end_year)
    if (!is.null(latest)) x <- most_recent(x, latest)
    x
  })
  parts <- Filter(Negate(is.null), parts)

  cols <- c(if (hilo && any(info$has_hilo)) c("codelow", "codehigh"),
            if (sd && any(info$has_sd)) "sd")
  out <- if (wide) {
    widen(parts, tags, labels, info, hilo, sd)
  } else {
    x <- parts[[1]]
    x <- rows(x, order(x$country_id, x$year, match(x$indicator, tags), method = "radix"))
    x$indicator <- labels[match(x$indicator, tags)]
    for (col in setdiff(cols, names(x))) x[[col]] <- rep(NA_real_, nrow(x))
    x[c("country_id", "year", "indicator", "value", cols)]
  }
  if (!nrow(out)) message("No values for these indicators, countries and years.")
  as_tbl(add_country_names(out, version, region))
}

# Arguments -------------------------------------------------------------------------

check_year <- function(x, arg) {
  if (!is.null(x) && (!is.numeric(x) || length(x) != 1 || is.na(x))) {
    stop("`", arg, "` must be a year, such as 2000.", call. = FALSE)
  }
}

check_count <- function(x, arg) {
  if (!is.null(x) && (!is.numeric(x) || length(x) != 1 || is.na(x) || x < 1 || x %% 1 != 0)) {
    stop("`", arg, "` must be a whole number, 1 or more.", call. = FALSE)
  }
}

# "a, b, c" for messages, shortened after a few names
name_list <- function(x, n = 5) {
  if (length(x) > n) x <- c(x[seq_len(n)], sprintf("and %d more", length(x) - n))
  paste(x, collapse = ", ")
}

# Indicators ------------------------------------------------------------------------

# Tags, group names and multiple-selection questions -> tags in the codebook, in the
# order given. Anything else is an error, with suggestions.
expand_indicators <- function(indicators, version) {
  if (is.null(indicators) || !length(indicators)) {
    stop("Which indicators? Give V-Dem tags such as \"v2x_polyarchy\", or a group such ",
         "as \"high_level\". Find them with searchdem().", call. = FALSE)
  }
  if (!is.character(indicators) || anyNA(indicators)) {
    stop("`indicators` must be V-Dem tags or group names, such as \"v2x_polyarchy\".",
         call. = FALSE)
  }
  cb <- mirror_table("codebook", version)
  groups <- mirror_table("groups", version)
  question_tags <- function(q) {
    opts <- cb[cb$question %in% q, , drop = FALSE]
    opts <- opts[order(match(opts$question, q), as.integer(sub(".*_", "", opts$tag))), ]
    opts$tag
  }

  tags <- character()
  unknown <- character()
  for (item in indicators) {
    group <- gsub(" +", "_", trimws(item))
    if (item %in% cb$tag) {
      tags <- c(tags, item)
    } else if (group %in% groups$group) {
      g <- groups[groups$group == group, , drop = FALSE]
      for (i in seq_len(nrow(g))) {
        tags <- c(tags, if (g$tag_type[i] == "question") question_tags(g$tag[i]) else g$tag[i])
      }
    } else if (item %in% cb$question) {
      tags <- c(tags, question_tags(item))
    } else if (identical(group, "background")) {
      stop("The \"background\" group (Freedom House, World Bank and other third-party ",
           "data) isn't available: the mirror leaves out third-party variables, which ",
           "V-Dem's license may not cover. Get them from the V-Dem download or their ",
           "original sources.", call. = FALSE)
    } else {
      unknown <- c(unknown, item)
    }
  }
  if (length(unknown)) unknown_indicators(unknown, version, cb, groups)
  unique(tags[tags %in% cb$tag])
}

# Column names for `tags`: a tag given a name, as in c(polyarchy = "v2x_polyarchy"),
# gets that name; the rest keep their tags. Only single tags can be renamed, a tag
# can't get two names, and the new columns can't clash with the others.
indicator_labels <- function(indicators, tags, cb, info, wide, region, hilo, sd) {
  nm <- names(indicators)
  named <- !is.null(nm) & !is.na(nm) & nzchar(trimws(nm))
  if (!any(named)) return(tags)
  old <- unname(indicators[named])
  new <- nm[named]

  groups <- unique(old[!old %in% cb$tag])
  if (length(groups)) {
    stop("Only single indicators can be renamed, not groups or questions with several ",
         "answers: ", paste0('"', groups, '"', collapse = ", "), ".\n",
         "Name each indicator instead, such as c(polyarchy = \"v2x_polyarchy\").",
         call. = FALSE)
  }
  pairs <- unique(data.frame(old = old, new = new))
  twice <- unique(pairs$old[duplicated(pairs$old)])
  if (length(twice)) {
    stop("Each indicator can have only one name; given two or more: ",
         paste0('"', twice, '"', collapse = ", "), ".", call. = FALSE)
  }
  labels <- tags
  labels[match(pairs$old, tags)] <- pairs$new

  # The columns the result will have, to catch clashes before downloading anything
  cols <- if (wide) {
    c(labels,
      if (hilo) paste0(rep(labels[info$has_hilo], each = 2), c("_codelow", "_codehigh")),
      if (sd) paste0(labels[info$has_sd], "_sd"))
  } else {
    labels
  }
  cols <- c("country_name", "country_text_id", "country_id", if (region) "region", "year",
            cols)
  clash <- unique(cols[duplicated(cols)])
  if (length(clash)) {
    stop("Two columns would have the same name: ", paste0('"', clash, '"', collapse = ", "),
         ". Choose other names.", call. = FALSE)
  }
  labels
}

unknown_indicators <- function(unknown, version, cb, groups) {
  known <- unique(c(cb$tag, groups$group, stats::na.omit(cb$question)))
  # Tags and groups of the latest version, for those added since this one
  latest <- mirror_versions()$latest
  in_latest <- if (!identical(version, latest)) {
    tryCatch({
      cb_latest <- mirror_table("codebook", latest)
      unique(c(cb_latest$tag, mirror_table("groups", latest)$group,
               stats::na.omit(cb_latest$question)))
    }, error = function(e) character())
  }
  hints <- character()
  for (u in unknown) {
    # Groups renamed since earlier versions of the package
    renamed <- c(big_5 = "high_level")[gsub(" +", "_", trimws(u))]
    if (!is.na(renamed)) {
      hints <- c(hints, sprintf('"%s" is now "%s".', u, renamed))
      next
    }
    if (u %in% in_latest || gsub(" +", "_", trimws(u)) %in% in_latest) {
      hints <- c(hints, sprintf('"%s" is in V-Dem %s, but not %s.', u, latest, version))
      next
    }
    close <- agrep(u, known, max.distance = 0.2, value = TRUE, ignore.case = TRUE)
    if (length(close)) {
      close <- close[order(utils::adist(u, close, ignore.case = TRUE))][seq_len(min(3, length(close)))]
      hints <- c(hints, sprintf('For "%s", did you mean %s?', u,
                                paste0('"', close, '"', collapse = " or ")))
    }
  }
  stop(sprintf("Not in V-Dem %s: %s.", version, paste0('"', unknown, '"', collapse = ", ")),
       if (length(hints)) paste0("\n", paste(hints, collapse = "\n")),
       "\nFind tags and groups with searchdem().", call. = FALSE)
}

# Countries -------------------------------------------------------------------------

# V-Dem's six politico-geographic regions (e_regionpol_6C, the ones in its Democracy
# Reports), in V-Dem's order: short labels for the region column, and V-Dem's names.
# `countries` takes either.
vdem_regions <- c("E. Europe & C. Asia", "Latin America", "MENA", "Sub-Saharan Africa",
                  "W. Europe & N. America", "Asia & Pacific")
vdem_region_names <- c("Eastern Europe and Central Asia", "Latin America and the Caribbean",
                       "The Middle East and North Africa", "Sub-Saharan Africa",
                       "Western Europe and North America", "Asia and Pacific")

region_factor <- function(code) factor(vdem_regions[code], levels = vdem_regions)

# Lowercase, without accents, periods, extra spaces or a leading "the", and "&" as
# "and": for matching names, so "turkiye" finds Turkiye, "Gambia" finds The Gambia and
# "E Europe and C Asia" finds E. Europe & C. Asia
name_key <- function(x) {
  x <- chartr(
    "\u00e1\u00e0\u00e2\u00e4\u00e3\u00e5\u00e7\u00e9\u00e8\u00ea\u00eb\u00ed\u00ec\u00ee\u00ef\u00f1\u00f3\u00f2\u00f4\u00f6\u00f5\u00fa\u00f9\u00fb\u00fc\u00fd\u00ff",
    "aaaaaaceeeeiiiinooooouuuuyy",
    tolower(enc2utf8(x))
  )
  x <- gsub("&", " and ", gsub(".", "", x, fixed = TRUE), fixed = TRUE)
  sub("^the ", "", gsub("\\s+", " ", trimws(x)))
}

# Country codes, country names and region names -> country_ids, all ignoring case.
# Anything else is an error, with suggestions.
country_ids <- function(countries, version) {
  ctry <- mirror_table("countries", version)
  code <- match(toupper(trimws(countries)), ctry$country_text_id)
  name <- match(name_key(countries), name_key(ctry$country_name))
  region <- match(name_key(countries), name_key(vdem_regions))
  region <- ifelse(is.na(region), match(name_key(countries), name_key(vdem_region_names)),
                   region)
  unknown <- countries[is.na(code) & is.na(name) & is.na(region)]
  if (length(unknown)) unknown_countries(unknown, ctry)
  ids <- c(ctry$country_id[c(code, name)], ctry$country_id[ctry$e_regionpol_6C %in% region])
  unique(ids[!is.na(ids)])
}

unknown_countries <- function(unknown, ctry) {
  known <- c(ctry$country_name, vdem_regions, vdem_region_names)
  hints <- character()
  for (u in unknown) {
    close <- agrep(name_key(u), name_key(known), max.distance = 0.2)
    if (length(close)) {
      close <- close[order(utils::adist(name_key(u), name_key(known[close])))]
      close <- known[close][seq_len(min(3, length(close)))]
      hints <- c(hints, sprintf('For "%s", did you mean %s?', u,
                                paste0('"', close, '"', collapse = " or ")))
    }
  }
  stop("Not a V-Dem country or region: ", paste0('"', unknown, '"', collapse = ", "), ".",
       if (length(hints)) paste0("\n", paste(hints, collapse = "\n")),
       "\nFind countries and their codes with country_search().", call. = FALSE)
}

# Filters ---------------------------------------------------------------------------

# Rows with at least `min_coders` coders. A row without a count (a year where V-Dem
# repeats an earlier election year's value) takes the count of the nearest earlier row
# that has one, for the same indicator and country. Measures without coder counts are
# all kept.
enough_coders <- function(x, min_coders) {
  if (!"nr" %in% names(x) || !nrow(x)) return(rep(TRUE, nrow(x)))
  o <- order(x$indicator, x$country_id, x$year, method = "radix")
  nr <- x$nr[o]
  pos <- seq_along(o)
  start <- cummax(ifelse(group_starts(x$indicator[o], x$country_id[o]), pos, 0L))
  last <- cummax(ifelse(is.na(nr), 0L, pos))
  filled <- ifelse(last >= start, nr[pmax(last, 1L)], NA)
  coded <- tapply(!is.na(x$nr), x$indicator, any)  # measures with coder counts at all
  keep <- !coded[x$indicator[o]] | (!is.na(filled) & filled >= min_coders)
  keep[order(o, method = "radix")]
}

# For each indicator and country, the `n` most recent years.
most_recent <- function(x, n) {
  if (!nrow(x)) return(x)
  x <- rows(x, order(x$indicator, x$country_id, -x$year, method = "radix"))
  pos <- seq_len(nrow(x))
  rank <- pos - cummax(ifelse(group_starts(x$indicator, x$country_id), pos, 0L)) + 1L
  rows(x, rank <= n)
}

# TRUE where a new indicator-country group starts, in data sorted by indicator, country
group_starts <- function(indicator, country_id) {
  n <- length(indicator)
  c(TRUE, indicator[-1] != indicator[-n] | country_id[-1] != country_id[-n])
}

# Output ----------------------------------------------------------------------------

# One row per country-year, one column per indicator (and its bounds and SD if asked),
# in the order the indicators were given, named by `labels`. `parts` holds the numeric
# ("FALSE") and text ("TRUE") indicators' long data.
widen <- function(parts, tags, labels, info, hilo, sd) {
  key <- function(x) x$country_id * 10000L + x$year
  keys <- sort(unique(unlist(lapply(parts, key))))
  out <- new_df(list(country_id = as.integer(keys %/% 10000L),
                     year = as.integer(keys %% 10000L)))
  at <- lapply(parts, function(x) match(key(x), keys))
  by_tag <- lapply(parts, function(x) split(seq_len(nrow(x)), x$indicator))
  for (i in seq_along(tags)) {
    tag <- tags[i]
    col_name <- labels[i]
    p <- if (info$value_type[i] == "text") "TRUE" else "FALSE"
    r <- by_tag[[p]][[tag]]
    if (is.null(r)) r <- integer()
    fields <- c(value = col_name,
                if (hilo && info$has_hilo[i]) c(codelow = paste0(col_name, "_codelow"),
                                                codehigh = paste0(col_name, "_codehigh")),
                if (sd && info$has_sd[i]) c(sd = paste0(col_name, "_sd")))
    for (f in names(fields)) {
      v <- parts[[p]][[f]][r]
      if (info$value_type[i] == "integer" && f != "sd") v <- as.integer(v)
      col <- v[rep(NA_integer_, length(keys))]
      col[at[[p]][r]] <- v
      out[[fields[[f]]]] <- col
    }
  }
  out
}

add_country_names <- function(x, version, region = FALSE) {
  ctry <- mirror_table("countries", version)
  i <- match(x$country_id, ctry$country_id)
  ids <- list(country_name = ctry$country_name[i],
              country_text_id = ctry$country_text_id[i],
              country_id = x$country_id)
  if (region) ids$region <- region_factor(ctry$e_regionpol_6C[i])
  new_df(c(ids, x[names(x) != "country_id"]))
}

# A data frame that prints as a tibble when the tibble package is loaded.
as_tbl <- function(x) {
  class(x) <- c("tbl_df", "tbl", "data.frame")
  x
}
