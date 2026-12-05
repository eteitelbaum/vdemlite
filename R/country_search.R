#' Find V-Dem countries and their codes
#'
#' Lists the countries in the V-Dem dataset, with their codes, regions and the years
#' they cover, or those whose name or code matches a search. Use the names or codes in
#' [fetchdem()]'s `countries`.
#'
#' V-Dem includes historical states (Baden, the Papal States, the German Democratic
#' Republic) and territories (Hong Kong, Somaliland, Zanzibar), so some countries cover
#' only part of the period. Regions are V-Dem's six politico-geographic regions
#' (`e_regionpol_6C`), as in its Democracy Reports, with short labels; see "Regions" in
#' [fetchdem()] for V-Dem's full names.
#'
#' @param pattern Text to search for in country names and codes, ignoring case and
#'   accents. It can be a regular expression, such as `"^south"`. Default: all
#'   countries.
#' @inheritParams fetchdem
#' @return A data frame (printed as a tibble if the tibble package is loaded) with one
#'   row per country, sorted by name: `country_name`, `country_text_id`, `country_id`,
#'   `region` (a factor, in V-Dem's order), and `first_year` and `last_year` with data.
#' @examplesIf interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")
#' # All countries
#' country_search()
#'
#' # Countries with "korea" in their name
#' country_search("korea")
#'
#' # The countries in a region
#' ctry <- country_search()
#' ctry[ctry$region == "Sub-Saharan Africa", ]
#' @export
country_search <- function(pattern = NULL, version = "latest") {
  if (!is.null(pattern) && (!is.character(pattern) || length(pattern) != 1 || is.na(pattern))) {
    stop("`pattern` must be one piece of text, such as \"korea\".", call. = FALSE)
  }
  version <- resolve_version(version)
  ctry <- mirror_table("countries", version)
  out <- new_df(list(
    country_name = ctry$country_name,
    country_text_id = ctry$country_text_id,
    country_id = ctry$country_id,
    region = region_factor(ctry$e_regionpol_6C),
    first_year = ctry$first_year,
    last_year = ctry$last_year
  ))
  out <- rows(out, order(name_key(out$country_name)))
  if (is.null(pattern)) return(as_tbl(out))

  term <- trimws(pattern)
  # Names as written and without accents, so "turkiye" finds Turkiye
  text <- paste(out$country_name, name_key(out$country_name), out$country_text_id)
  plain <- function(e) grepl(tolower(term), tolower(text), fixed = TRUE)
  hit <- tryCatch(grepl(term, text, ignore.case = TRUE), error = plain, warning = plain)
  out <- rows(out, hit)
  if (!nrow(out)) {
    message(sprintf('No V-Dem %s country matches "%s".', version, pattern))
  }
  as_tbl(out)
}
