#' Summarize a V-Dem indicator by country
#'
#' Summary statistics for one indicator, for each country and for all the countries
#' together: how many years have a value, the share of years missing, and the mean,
#' standard deviation, minimum, median and maximum. A quick way to see an indicator's
#' coverage and range before using it.
#'
#' Missing years are counted against the years each country is in the V-Dem dataset
#' (East Germany, for instance, only until 1990). A country V-Dem covers in the years
#' asked for but with no values for the indicator is kept, as 100% missing; a country
#' V-Dem doesn't cover in those years is left out.
#'
#' For a formatted table, pass the result to `gt::gt()` or `DT::datatable()` (these
#' need the gt or DT package).
#'
#' @param indicator One V-Dem tag, such as `"v2x_polyarchy"`. Find tags with
#'   [searchdem()].
#' @inheritParams fetchdem
#' @return A data frame (printed as a tibble if the tibble package is loaded) with
#'   one row for all the countries together (`country_name` "All countries") and one
#'   per country: `country_name`, `country_text_id`, `years` (years with a value),
#'   `missing_pct`, `unique` (number of distinct values), `mean`, `sd`, `min`,
#'   `median` and `max`. The indicator's tag and name and the years are in the
#'   attributes `indicator`, `name` and `years`, and in a message.
#' @examplesIf interactive() || identical(Sys.getenv("IN_PKGDOWN"), "true")
#' # The liberal democracy index, all countries and years
#' summarizedem("v2x_libdem")
#'
#' # The electoral democracy index for the BRICS, 2000-2020
#' summarizedem("v2x_polyarchy", start_year = 2000, end_year = 2020,
#'              countries = c("BRA", "RUS", "IND", "CHN", "ZAF"))
#' @export
summarizedem <- function(indicator,
                         start_year = NULL,
                         end_year = NULL,
                         countries = NULL,
                         version = "latest") {
  if (missing(indicator) || is.null(indicator)) {
    stop("Which indicator? Give one V-Dem tag, such as \"v2x_polyarchy\".", call. = FALSE)
  }
  if (!is.character(indicator) || length(indicator) != 1 || is.na(indicator)) {
    stop("`indicator` must be one V-Dem tag, such as \"v2x_polyarchy\".", call. = FALSE)
  }
  version <- resolve_version(version)
  tag <- expand_indicators(indicator, version)
  if (length(tag) != 1) {
    stop(sprintf('"%s" is a group of %d indicators; summarizedem() takes one. ', indicator,
                 length(tag)), sprintf('See them with searchdem("%s").', indicator),
         call. = FALSE)
  }
  cb <- mirror_table("codebook", version)
  info <- cb[match(tag, cb$tag), , drop = FALSE]
  if (info$value_type == "text") {
    stop(tag, " holds text (", info$name, "), so it can't be summarized.", call. = FALSE)
  }

  x <- fetchdem(tag, start_year = start_year, end_year = end_year, countries = countries,
                wide = FALSE, version = version)
  # The country-years V-Dem covers in the period: the denominator for missing years
  cy <- mirror_table("country_years", version)
  ctry <- mirror_table("countries", version)
  if (!is.null(countries)) cy <- rows(cy, cy$country_id %in% ctry$country_id[ctry$country_text_id %in% toupper(countries)])
  if (!is.null(start_year)) cy <- rows(cy, cy$year >= start_year)
  if (!is.null(end_year)) cy <- rows(cy, cy$year <= end_year)

  ids <- unique(cy$country_id)
  ids <- ids[order(ctry$country_name[match(ids, ctry$country_id)])]
  values <- split(x$value, factor(x$country_id, ids))
  covered <- tabulate(match(cy$country_id, ids), length(ids))
  stats <- rbind(summarize_values(x$value, nrow(cy)),
                 do.call(rbind, Map(summarize_values, values, covered)))
  i <- match(ids, ctry$country_id)
  out <- new_df(c(
    list(country_name = c("All countries", ctry$country_name[i]),
         country_text_id = c(NA, ctry$country_text_id[i])),
    as.list(stats)
  ))

  years <- if (nrow(cy)) range(cy$year) else c(NA, NA)
  name <- trimws(gsub("\\s+", " ", info$name))
  message(sprintf("%s (%s), %s-%s, %d %s", name, tag, years[1], years[2], length(ids),
                  if (length(ids) == 1) "country" else "countries"))
  out <- as_tbl(out)
  attr(out, "indicator") <- tag
  attr(out, "name") <- name
  attr(out, "years") <- years
  out
}

summarize_values <- function(v, covered) {
  n <- length(v)
  stat <- function(f) if (n) as.numeric(f(v)) else NA_real_
  data.frame(
    years = n,
    missing_pct = if (covered) 100 * (1 - n / covered) else NA_real_,
    unique = length(unique(v)),
    mean = stat(mean),
    sd = if (n > 1) stats::sd(v) else NA_real_,
    min = stat(min),
    median = stat(stats::median),
    max = stat(max)
  )
}
