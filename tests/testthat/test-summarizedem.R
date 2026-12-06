# summarizedem() against the mirror sample: SWE, USA, IND, VEN, ERI, SOM, DDR.

test_that("one row for all countries, then one per country in alphabetical order", {
  local_mirror()
  expect_message(x <- summarizedem("v2x_polyarchy"),
                 "Electoral democracy index \\(v2x_polyarchy\\), 1789-2025, 7 countries")
  expect_s3_class(x, c("tbl_df", "tbl", "data.frame"), exact = TRUE)
  expect_named(x, c("country_name", "country_text_id", "years", "missing_pct", "unique",
                    "mean", "sd", "min", "median", "max"))
  expect_equal(x$country_name[1], "All countries")
  expect_true(is.na(x$country_text_id[1]))
  expect_equal(x$country_name[-1], sort(x$country_name[-1]))
  expect_equal(attr(x, "indicator"), "v2x_polyarchy")
  expect_equal(attr(x, "years"), c(1789, 2025))
})

test_that("statistics match the data from fetchdem()", {
  local_mirror()
  x <- suppressMessages(summarizedem("v2x_polyarchy", start_year = 2000, end_year = 2020,
                                     countries = c("SWE", "IND")))
  d <- fetchdem("v2x_polyarchy", start_year = 2000, end_year = 2020,
                countries = c("SWE", "IND"))
  ind <- d$v2x_polyarchy[d$country_text_id == "IND"]
  r <- x[x$country_text_id %in% "IND", ]
  expect_equal(r$years, 21)
  expect_equal(r$missing_pct, 0)
  expect_equal(r$mean, mean(ind))
  expect_equal(r$sd, sd(ind))
  expect_equal(r$median, median(ind))
  expect_equal(c(r$min, r$max), range(ind))
  expect_equal(r$unique, length(unique(ind)))
  expect_equal(x$mean[1], mean(d$v2x_polyarchy))
  expect_equal(x$years[1], 42)
})

test_that("missing years are counted against the years V-Dem covers each country", {
  local_mirror()
  # v2elfrfair has values from a country's first election on; Eritrea's stop in 1965
  x <- suppressMessages(summarizedem("v2elfrfair", start_year = 1991))
  eri <- x[x$country_text_id %in% "ERI", ]
  expect_equal(eri$years, 0)
  expect_equal(eri$missing_pct, 100)
  expect_true(is.na(eri$mean))
  # East Germany isn't in V-Dem after 1990, so from 1991 it's left out
  expect_false("DDR" %in% x$country_text_id)
  ddr <- suppressMessages(summarizedem("v2x_polyarchy", countries = "DDR"))
  expect_equal(ddr$years[2], 42)
  expect_equal(ddr$missing_pct[2], 0)
})

test_that("one numeric indicator only", {
  local_mirror()
  expect_error(summarizedem(), "Which indicator")
  expect_error(summarizedem(c("v2x_polyarchy", "v2x_libdem")), "one V-Dem tag")
  expect_error(summarizedem("high_level"), "group of 5 indicators")
  expect_error(summarizedem("v2exnamhos"), "holds text")
  expect_error(summarizedem("v2x_polyarcy"), "did you mean")
})
