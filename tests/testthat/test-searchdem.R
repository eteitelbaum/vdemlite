# searchdem() against the mirror sample (34 indicators: the five high-level indices, v2xel_frefair,
# v2elfrfair and its versions, e_v2x_polyarchy_3C, v2exnamhos, the v2elsnlfc options).

test_that("lists one row per variable, with its versions", {
  local_mirror()
  x <- searchdem()
  expect_s3_class(x, c("tbl_df", "tbl", "data.frame"), exact = TRUE)
  expect_named(x, c("tag", "name", "description", "versions", "group", "first_year",
                    "last_year", "countries"))
  expect_false(anyNA(x$description))
  expect_setequal(x$tag, c("v2x_polyarchy", "v2x_libdem", "v2x_partipdem", "v2x_delibdem",
                           "v2x_egaldem", "v2xel_frefair", "v2elfrfair", "v2exnamhos",
                           "v2elsnlfc"))
  expect_equal(x$versions[x$tag == "v2elfrfair"], "osp, ord, mean")
  expect_equal(x$versions[x$tag == "v2x_polyarchy"], "3C")
  expect_equal(x$versions[x$tag == "v2elsnlfc"], "22 options")
  expect_equal(x$name[x$tag == "v2elfrfair"], "Election free and fair")
  expect_equal(x$first_year[x$tag == "v2x_polyarchy"], 1789)
})

test_that("versions = TRUE lists every version and option", {
  local_mirror()
  x <- searchdem(versions = TRUE)
  expect_named(x, c("tag", "name", "description", "version", "group", "first_year",
                    "last_year", "countries"))
  expect_equal(x$group[x$tag == "v2x_libdem"], "v2x_libdem_all")
  expect_equal(nrow(x), 34)
  expect_equal(x$version[x$tag == "v2elfrfair_osp"], "osp")
  expect_match(x$name[x$tag == "v2elsnlfc_0"], ": Rural$")
  expect_setequal(searchdem("v2elfrfair", versions = TRUE)$tag,
                  c("v2elfrfair", "v2elfrfair_osp", "v2elfrfair_ord", "v2elfrfair_mean"))
})

test_that("searches tags, names and option labels, ignoring case", {
  local_mirror()
  expect_equal(searchdem("LIBERAL")$tag, "v2x_libdem")
  # v2xel_frefair (the clean elections index) by its description
  expect_setequal(searchdem("free and fair")$tag, c("v2elfrfair", "v2elsnlfc", "v2xel_frefair"))
  expect_equal(searchdem("rural")$tag, "v2elsnlfc")      # an option label
  expect_equal(searchdem("v2elfrfair_ord")$tag, "v2elfrfair")  # a version finds its variable
  expect_setequal(searchdem("liberal|deliberative")$tag, c("v2x_libdem", "v2x_delibdem"))
  expect_message(x <- searchdem("freedom (of"), "Nothing")  # not a valid regex: plain text
  expect_equal(nrow(x), 0)
})

test_that("groups and questions list what fetchdem() would fetch", {
  local_mirror()
  big5 <- c("v2x_delibdem", "v2x_egaldem", "v2x_libdem", "v2x_partipdem", "v2x_polyarchy")
  expect_equal(searchdem("high_level")$tag, big5)
  expect_equal(searchdem("high level")$tag, big5)
  expect_equal(searchdem("v2elsnlfc")$tag, "v2elsnlfc")
  expect_equal(nrow(searchdem("v2elsnlfc", versions = TRUE)), 22)
  expect_equal(searchdem("v2x_libdem_all")$tag,
               unique(sub("_(osp|ord|mean)$", "", names(fetchdem("v2x_libdem_all"))[-(1:4)])))
})

test_that("an index points to its group", {
  local_mirror()
  x <- searchdem()
  expect_equal(x$group[x$tag == "v2x_libdem"], "v2x_libdem_all")
  expect_equal(x$group[x$tag == "v2xel_frefair"], "v2xel_frefair_all")
  expect_true(is.na(x$group[x$tag == "v2elfrfair"]))
  expect_true(is.na(x$versions[x$tag == "v2xel_frefair"]))
  expect_equal(searchdem("liberal")$group, "v2x_libdem_all")
  expect_message(x <- searchdem("v2x_libdem"), 'searchdem\\("v2x_libdem_all"\\)')
  expect_equal(x$tag, "v2x_libdem")
})

test_that("the tags it finds work in fetchdem()", {
  local_mirror()
  x <- fetchdem(searchdem("free and fair")$tag, start_year = 2025)
  expect_true(all(c("v2elfrfair", paste0("v2elsnlfc_", 0:21)) %in% names(x)))
})

test_that("searches and shows descriptions, shared by versions and options", {
  mirror <- local_mirror()
  edit_codebook(mirror, function(cb) {
    cb$description <- NA_character_
    cb$description[cb$cb_tag == "v2elfrfair"] <- "Whether ballot stuffing and intimidation spoiled the vote."
    cb$description[cb$cb_tag == "v2elsnlfc"] <- "Which groups are kept off the ballot."
    cb
  })
  expect_equal(searchdem("ballot stuffing")$tag, "v2elfrfair")
  expect_equal(searchdem("kept off")$tag, "v2elsnlfc")
  x <- searchdem("ballot", versions = TRUE)
  expect_setequal(x$tag, c("v2elfrfair", "v2elfrfair_osp", "v2elfrfair_ord", "v2elfrfair_mean",
                           paste0("v2elsnlfc_", 0:21)))
  expect_equal(unique(x$description[x$tag == "v2elfrfair_ord"]),
               "Whether ballot stuffing and intimidation spoiled the vote.")
})

test_that("works with a mirror version that has no descriptions", {
  mirror <- local_mirror()
  edit_codebook(mirror, function(cb) cb[names(cb) != "description"])
  x <- searchdem()
  expect_named(x, c("tag", "name", "versions", "group", "first_year", "last_year",
                    "countries"))
  expect_equal(x$group[x$tag == "v2x_libdem"], "v2x_libdem_all")
  expect_equal(searchdem("LIBERAL")$tag, "v2x_libdem")
  expect_named(searchdem(versions = TRUE), c("tag", "name", "version", "group", "first_year",
                                             "last_year", "countries"))
})

test_that("bad arguments are errors", {
  local_mirror()
  expect_error(searchdem(c("a", "b")), "one piece of text")
  expect_error(searchdem(1), "one piece of text")
  expect_error(searchdem(versions = NA), "TRUE or FALSE")
  expect_error(searchdem(version = "v15"), "isn't in the mirror")
})
