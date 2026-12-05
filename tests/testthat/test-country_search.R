test_that("lists every country, sorted by name, with region and years", {
  local_mirror()
  x <- country_search()
  expect_s3_class(x, c("tbl_df", "tbl", "data.frame"), exact = TRUE)
  expect_named(x, c("country_name", "country_text_id", "country_id", "region",
                    "first_year", "last_year"))
  expect_equal(x$country_name, c("Eritrea", "German Democratic Republic", "India", "Somalia",
                                 "Sweden", "United States of America", "Venezuela"))
  expect_equal(levels(x$region), vdem_regions)
  ddr <- x[x$country_text_id == "DDR", ]
  expect_equal(c(ddr$first_year, ddr$last_year), c(1949, 1990))
})

test_that("searches names and codes, ignoring case, as text or a regular expression", {
  local_mirror()
  expect_equal(country_search("sweden")$country_text_id, "SWE")
  expect_equal(country_search("ddr")$country_name, "German Democratic Republic")
  expect_equal(country_search("^s")$country_text_id, c("SOM", "SWE"))
  expect_equal(country_search("Rep")$country_text_id, "DDR")
  expect_message(country_search("("), "No V-Dem")  # not a valid regex: searched as text
  expect_message(country_search("Atlantis"), 'No V-Dem v16 country matches "Atlantis"')
  expect_error(country_search(c("a", "b")), "one piece of text")
})

test_that("summarizedem() takes names and regions too", {
  local_mirror()
  x <- suppressMessages(summarizedem("v2x_polyarchy", countries = "Sub-Saharan Africa"))
  expect_equal(x$country_name, c("All countries", "Eritrea", "Somalia"))
})
