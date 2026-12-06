# fetchdem() against the mirror sample: 7 countries (SWE, USA, IND, VEN, ERI, SOM, DDR).

test_that("returns one row per country-year and one column per indicator", {
  local_mirror()
  x <- fetchdem(c("v2x_polyarchy", "v2x_libdem"))
  expect_s3_class(x, c("tbl_df", "tbl", "data.frame"), exact = TRUE)
  expect_named(x, c("country_name", "country_text_id", "country_id", "year",
                    "v2x_polyarchy", "v2x_libdem"))
  expect_false(anyDuplicated(x[c("country_id", "year")]) > 0)
  expect_identical(order(x$country_id, x$year), seq_len(nrow(x)))
  expect_setequal(x$country_text_id, c("SWE", "USA", "IND", "VEN", "ERI", "SOM", "DDR"))
  expect_equal(min(x$year), 1789)
  swe <- x[x$country_text_id == "SWE" & x$year == 2020, ]
  expect_equal(swe$v2x_polyarchy, 0.901)
  expect_equal(swe$country_name, "Sweden")
})

test_that("the old argument order still works", {
  local_mirror()
  x <- fetchdem("v2x_polyarchy", 2000, 2005, "SWE")
  expect_equal(x$year, 2000:2005)
  expect_equal(unique(x$country_text_id), "SWE")
})

test_that("years and countries filter", {
  local_mirror()
  x <- fetchdem("v2x_polyarchy", start_year = 2020, countries = c("usa", "IND"))
  expect_setequal(x$country_text_id, c("USA", "IND"))
  expect_equal(range(x$year), c(2020, 2025))
  expect_equal(max(fetchdem("v2x_polyarchy", end_year = 1950)$year), 1950)
})

test_that("countries can be names or regions, ignoring case and accents", {
  local_mirror()
  codes <- function(...) {
    x <- suppressMessages(fetchdem("v2x_polyarchy", start_year = 2020, ...))
    sort(unique(x$country_text_id))
  }
  expect_equal(codes(countries = c("sweden", "United States of America")), c("SWE", "USA"))
  expect_equal(codes(countries = "the german democratic republic"), character())  # ended 1990
  expect_equal(codes(countries = c("Sub-Saharan Africa", "India")), c("ERI", "IND", "SOM"))
  expect_equal(codes(countries = "western europe and north america"), c("SWE", "USA"))
  expect_equal(codes(countries = "The Middle East and North Africa"), character())  # none in the sample
  expect_equal(codes(countries = "W. Europe & N. America"), c("SWE", "USA"))
  old <- fetchdem("v2x_polyarchy", start_year = 1980, end_year = 1980,
                  countries = c("latin america", "e europe and c asia"))
  expect_equal(sort(old$country_text_id), c("DDR", "VEN"))
  expect_equal(codes(countries = "Latin America and the Caribbean"), "VEN")
  expect_equal(name_key(c("T\u00fcrkiye", "The  Gambia ")), c("turkiye", "gambia"))
})

test_that("unknown countries are an error with suggestions", {
  local_mirror()
  expect_error(fetchdem("v2x_polyarchy", countries = c("SWE", "United States")),
               'Not a V-Dem country or region: "United States".\nFor "United States", did you mean "United States of America"?',
               fixed = TRUE)
  expect_error(fetchdem("v2x_polyarchy", countries = "Subsaharan Africa"), '"Sub-Saharan Africa"')
  expect_error(fetchdem("v2x_polyarchy", countries = "Atlantis"), "country_search()", fixed = TRUE)
})

test_that("region = TRUE adds the region as a factor, after the country columns", {
  local_mirror()
  x <- fetchdem("v2x_polyarchy", start_year = 1980, end_year = 1980, region = TRUE)
  expect_named(x, c("country_name", "country_text_id", "country_id", "region", "year",
                    "v2x_polyarchy"))
  expect_s3_class(x$region, "factor")
  expect_equal(levels(x$region), vdem_regions)
  expect_equal(as.character(x$region[x$country_text_id == "DDR"]), "E. Europe & C. Asia")
  expect_equal(as.character(x$region[x$country_text_id == "IND"]), "Asia & Pacific")
  long <- fetchdem("v2x_polyarchy", countries = "SWE", start_year = 2025, wide = FALSE,
                   region = TRUE)
  expect_named(long, c("country_name", "country_text_id", "country_id", "region", "year",
                       "indicator", "value"))
  # "region" is then taken as a new name, but free otherwise
  expect_error(fetchdem(c(region = "v2x_polyarchy"), region = TRUE), '"region"')
  expect_named(fetchdem(c(region = "v2x_polyarchy"), start_year = 2025)[5], "region")
  expect_error(fetchdem("v2x_polyarchy", region = NA), "TRUE or FALSE")
})

test_that("groups and multiple-selection questions expand", {
  local_mirror()
  big5 <- c("v2x_delibdem", "v2x_egaldem", "v2x_libdem", "v2x_partipdem", "v2x_polyarchy")
  expect_named(fetchdem("high_level", start_year = 2025), c(names(fetchdem("v2x_libdem"))[1:4], big5))
  expect_identical(names(fetchdem("high level", start_year = 2025)),
                   names(fetchdem("high_level", start_year = 2025)))
  # tags and groups together, no duplicates, in the order given
  x <- fetchdem(c("v2elfrfair", "high_level"), start_year = 2025)
  expect_equal(names(x)[-(1:4)], c("v2elfrfair", big5))
  # a question gives its options in numeric order
  q <- fetchdem("v2elsnlfc", countries = "IND", start_year = 2025)
  expect_equal(names(q)[-(1:4)], paste0("v2elsnlfc_", 0:21))
})

test_that("long format has indicator and value, in the order asked", {
  local_mirror()
  x <- fetchdem(c("v2x_polyarchy", "v2x_libdem"), start_year = 2024, countries = "SWE",
                wide = FALSE)
  expect_named(x, c("country_name", "country_text_id", "country_id", "year",
                    "indicator", "value"))
  expect_equal(x$indicator, rep(c("v2x_polyarchy", "v2x_libdem"), 2))
  w <- fetchdem(c("v2x_polyarchy", "v2x_libdem"), start_year = 2024, countries = "SWE")
  expect_equal(x$value[x$indicator == "v2x_libdem"], w$v2x_libdem)
})

test_that("named indicators are renamed, with their bounds, SD and long form", {
  local_mirror()
  x <- fetchdem(c(polyarchy = "v2x_polyarchy", "v2x_libdem"), start_year = 2024,
                countries = "SWE", hilo = TRUE, sd = TRUE)
  expect_named(x, c("country_name", "country_text_id", "country_id", "year",
                    "polyarchy", "polyarchy_codelow", "polyarchy_codehigh", "polyarchy_sd",
                    "v2x_libdem", "v2x_libdem_codelow", "v2x_libdem_codehigh",
                    "v2x_libdem_sd"))
  plain <- fetchdem("v2x_polyarchy", start_year = 2024, countries = "SWE", hilo = TRUE)
  expect_equal(x$polyarchy, plain$v2x_polyarchy)
  expect_equal(x$polyarchy_codelow, plain$v2x_polyarchy_codelow)

  long <- fetchdem(c(polyarchy = "v2x_polyarchy", "v2x_libdem"), start_year = 2024,
                   countries = "SWE", wide = FALSE)
  expect_equal(long$indicator, rep(c("polyarchy", "v2x_libdem"), 2))

  # with a group holding the same tag, the tag is renamed and appears once
  g <- fetchdem(c("high_level", polyarchy = "v2x_polyarchy"), start_year = 2025)
  expect_true("polyarchy" %in% names(g))
  expect_false("v2x_polyarchy" %in% names(g))
  # the same name twice is fine
  expect_named(fetchdem(c(p = "v2x_polyarchy", p = "v2x_polyarchy"), start_year = 2025)[5], "p")
})

test_that("renaming groups, one tag two ways, or clashing names are errors", {
  local_mirror()
  expect_error(fetchdem(c(dem = "high_level")), "not groups")
  expect_error(fetchdem(c(snl = "v2elsnlfc")), "not groups")
  expect_error(fetchdem(c(a = "v2x_polyarchy", b = "v2x_polyarchy")), "only one name")
  expect_error(fetchdem(c(year = "v2x_polyarchy")), '"year"')
  expect_error(fetchdem(c(dem = "v2x_polyarchy", dem = "v2x_libdem")), '"dem"')
  expect_error(fetchdem(c(v2x_libdem = "v2x_polyarchy", "v2x_libdem")), '"v2x_libdem"')
  expect_error(fetchdem(c(x_sd = "v2x_polyarchy", x = "v2x_libdem"), sd = TRUE), '"x_sd"')
  # without sd, that last one is fine
  expect_named(fetchdem(c(x_sd = "v2x_polyarchy", x = "v2x_libdem"), start_year = 2025)[5:6],
               c("x_sd", "x"))
  # a misspelled tag still gets suggestions
  expect_error(fetchdem(c(p = "v2x_polyarcy")), "did you mean")
})

test_that("hilo and sd add V-Dem's columns where a measure has them", {
  local_mirror()
  expect_message(
    expect_message(
      x <- fetchdem(c("v2x_polyarchy", "v2elfrfair_mean"), start_year = 2025, hilo = TRUE,
                    sd = TRUE),
      "No `codelow`/`codehigh` for v2elfrfair_mean"
    ),
    "No `sd` for v2elfrfair_mean"
  )
  expect_equal(names(x)[-(1:4)], c("v2x_polyarchy", "v2x_polyarchy_codelow",
                                   "v2x_polyarchy_codehigh", "v2x_polyarchy_sd",
                                   "v2elfrfair_mean"))
  expect_true(all(x$v2x_polyarchy_codelow <= x$v2x_polyarchy_codehigh))
  l <- suppressMessages(fetchdem(c("v2x_polyarchy", "v2elfrfair_mean"), start_year = 2025,
                                 hilo = TRUE, wide = FALSE))
  expect_named(l, c("country_name", "country_text_id", "country_id", "year", "indicator",
                    "value", "codelow", "codehigh"))
  expect_true(all(is.na(l$codelow[l$indicator == "v2elfrfair_mean"])))
  expect_equal(l$codelow[l$indicator == "v2x_polyarchy"], x$v2x_polyarchy_codelow)
})

test_that("integer and text indicators keep their types in wide format", {
  local_mirror()
  x <- suppressMessages(fetchdem(c("v2x_polyarchy", "v2elfrfair_ord", "v2exnamhos"),
                                 countries = "SWE", start_year = 2020, hilo = TRUE))
  expect_type(x$v2elfrfair_ord, "integer")
  expect_type(x$v2elfrfair_ord_codelow, "integer")
  expect_type(x$v2exnamhos, "character")
  expect_type(x$v2x_polyarchy, "double")
  expect_equal(x$v2exnamhos[x$year == 2020], "Carl XVI Gustaf")
})

test_that("text indicators in long format: alone yes, with numbers no", {
  local_mirror()
  x <- fetchdem("v2exnamhos", countries = "SWE", start_year = 2025, wide = FALSE)
  expect_type(x$value, "character")
  expect_error(fetchdem(c("v2x_polyarchy", "v2exnamhos"), wide = FALSE),
               "Text indicators can't share.*v2exnamhos")
})

test_that("latest gives each country's most recent years, within the years asked", {
  local_mirror()
  x <- fetchdem("v2elfrfair", latest = 1)
  expect_equal(nrow(x), 7)
  expect_equal(x$year[x$country_text_id == "DDR"], 1990)
  expect_equal(x$year[x$country_text_id == "SOM"], 1991)
  expect_equal(x$year[x$country_text_id == "ERI"], 1965)
  # with start_year, countries whose data stop earlier drop out
  y <- fetchdem("v2elfrfair", start_year = 2015, latest = 1)
  expect_setequal(y$country_text_id, c("SWE", "USA", "IND", "VEN"))
  expect_true(all(y$year == 2025))
  # latest = 2, and per indicator
  z <- fetchdem(c("v2elfrfair", "v2x_polyarchy"), countries = "DDR", latest = 2, wide = FALSE)
  expect_equal(z$year[z$indicator == "v2x_polyarchy"], c(1989, 1990))
  expect_equal(z$year[z$indicator == "v2elfrfair"], c(1989, 1990))
})

test_that("min_coders uses the coded year's count for repeated values", {
  local_mirror()
  raw <- vdemlite:::mirror_indicators("v2elfrfair", "v16")
  raw <- raw[order(raw$country_id, raw$year), ]
  filled <- unlist(lapply(split(raw$nr, raw$country_id), function(n) {
    for (i in seq_along(n)[-1]) if (is.na(n[i])) n[i] <- n[i - 1]
    n
  }))
  expect_true(any(is.na(raw$nr)))  # the sample has repeated values
  for (k in c(1, 5, 10)) {
    expect_equal(nrow(fetchdem("v2elfrfair", min_coders = k)), sum(filled >= k))
  }
  # every version of the variable is filtered the same way
  a <- fetchdem("v2elfrfair", min_coders = 5)
  b <- fetchdem("v2elfrfair_osp", min_coders = 5)
  expect_equal(a[1:4], b[1:4])
  # the nr column is not changed, and isn't in the output
  expect_false("nr" %in% names(fetchdem("v2elfrfair", min_coders = 5, wide = FALSE)))
})

test_that("min_coders keeps measures without coder counts, and says so", {
  local_mirror()
  expect_message(
    x <- fetchdem(c("v2x_polyarchy", "v2elfrfair"), min_coders = 5, wide = FALSE),
    "No coder counts for v2x_polyarchy"
  )
  expect_equal(sum(x$indicator == "v2x_polyarchy"), nrow(fetchdem("v2x_polyarchy")))
})

test_that("min_coders comes before latest", {
  local_mirror()
  # India's elections: 2019 had 15 coders, 2024 had 14. With min_coders = 15, 2024 and
  # 2025 (which repeats 2024) drop out; 2023 repeats 2019, so it is the latest left.
  x <- fetchdem("v2elfrfair", countries = "IND", min_coders = 15, latest = 1)
  expect_equal(x$year, 2023)
  expect_equal(fetchdem("v2elfrfair", countries = "IND", latest = 1)$year, 2025)
})

test_that("unknown indicators are an error with suggestions", {
  local_mirror()
  expect_error(fetchdem("big_5"), '"big_5" is now "high_level"', fixed = TRUE)
  expect_error(fetchdem("v2x_polyarcy"), 'Not in V-Dem v16: "v2x_polyarcy".*did you mean "v2x_polyarchy"')
  expect_error(fetchdem(c("v2x_polyarchy", "nonsense_xyz")), '"nonsense_xyz"')
  expect_error(fetchdem("background"), "third-party")
  expect_error(fetchdem(), "Which indicators")
  expect_error(fetchdem(character()), "Which indicators")
  expect_error(fetchdem(1), "must be V-Dem tags")
})

test_that("asking an older version for something added since says so", {
  mirror <- local_mirror()
  # An older version: v16's files without the stock index groups
  v15 <- file.path(mirror, "v15")
  dir.create(v15)
  file.copy(list.files(file.path(mirror, "v16"), full.names = TRUE), v15, recursive = TRUE)
  groups <- nanoparquet::read_parquet(file.path(v15, "groups.parquet"))
  nanoparquet::write_parquet(groups[!grepl("_stock_all$", groups$group), ],
                             file.path(v15, "groups.parquet"))
  m <- jsonlite::read_json(file.path(v15, "manifest.json"))
  m$tables$groups$bytes <- file.size(file.path(v15, "groups.parquet"))
  m$tables$groups$md5 <- unname(tools::md5sum(file.path(v15, "groups.parquet")))
  jsonlite::write_json(m, file.path(v15, "manifest.json"), auto_unbox = TRUE, digits = NA)
  v <- jsonlite::read_json(file.path(mirror, "versions.json"))
  v$versions <- c(list(list(version = "v15", path = "v15/")), v$versions)
  jsonlite::write_json(v, file.path(mirror, "versions.json"), auto_unbox = TRUE)

  expect_error(fetchdem("v2x_libdem_stock_all", version = "v15"),
               '"v2x_libdem_stock_all" is in V-Dem v16, but not v15.', fixed = TRUE)
  expect_error(fetchdem("v2x_polyarcy", version = "v15"), 'did you mean "v2x_polyarchy"')
})

test_that("bad arguments are errors", {
  local_mirror()
  expect_error(fetchdem("v2x_polyarchy", countries = "XYZ"), 'Not a V-Dem country or region: "XYZ"')
  expect_error(fetchdem("v2x_polyarchy", start_year = 2020, end_year = 2010), "after")
  expect_error(fetchdem("v2x_polyarchy", start_year = "2000"), "must be a year")
  expect_error(fetchdem("v2x_polyarchy", latest = 0), "whole number")
  expect_error(fetchdem("v2x_polyarchy", latest = 1.5), "whole number")
  expect_error(fetchdem("v2x_polyarchy", min_coders = -1), "whole number")
  expect_error(fetchdem("v2x_polyarchy", wide = NA), "TRUE or FALSE")
  expect_error(fetchdem("v2x_polyarchy", version = "v15"), "isn't in the mirror")
})

test_that("versions can be given several ways", {
  local_mirror()
  expect_identical(fetchdem("v2x_polyarchy", version = 16), fetchdem("v2x_polyarchy"))
})

test_that("no matching values gives an empty table and a message", {
  local_mirror()
  expect_message(x <- fetchdem("v2x_polyarchy", countries = "DDR", start_year = 2000),
                 "No values")
  expect_equal(nrow(x), 0)
  expect_named(x, c("country_name", "country_text_id", "country_id", "year", "v2x_polyarchy"))
  expect_message(y <- fetchdem("v2x_polyarchy", countries = "DDR", start_year = 2000,
                               wide = FALSE), "No values")
  expect_equal(nrow(y), 0)
})
