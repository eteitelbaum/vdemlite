# searchdem() against the mirror sample (34 indicators: the five high-level indices, v2xel_frefair,
# v2elfrfair and its forms, e_v2x_polyarchy_3C, v2exnamhos, the v2elsnlfc options).

test_that("lists one row per variable, with its forms", {
  local_mirror()
  x <- searchdem()
  expect_s3_class(x, c("tbl_df", "tbl", "data.frame"), exact = TRUE)
  expect_named(x, c("tag", "name", "description", "section", "forms", "group", "scale_min",
                    "scale_max", "first_year", "last_year", "countries"))
  expect_false(anyNA(x$description))
  expect_setequal(x$tag, c("v2x_polyarchy", "v2x_libdem", "v2x_partipdem", "v2x_delibdem",
                           "v2x_egaldem", "v2xel_frefair", "v2elfrfair", "v2exnamhos",
                           "v2elsnlfc"))
  expect_equal(x$forms[x$tag == "v2elfrfair"], "osp, ord, mean")
  expect_equal(x$forms[x$tag == "v2x_polyarchy"], "3C")
  expect_equal(x$forms[x$tag == "v2elsnlfc"], "22 options")
  expect_equal(x$name[x$tag == "v2elfrfair"], "Election free and fair")
  expect_equal(x$first_year[x$tag == "v2x_polyarchy"], 1789)
})

test_that("forms = TRUE lists every form and option", {
  local_mirror()
  x <- searchdem(forms = TRUE)
  expect_named(x, c("tag", "name", "description", "section", "form", "group", "scale_min",
                    "scale_max", "first_year", "last_year", "countries"))
  expect_equal(x$group[x$tag == "v2x_libdem"], "v2x_libdem_all")
  expect_equal(nrow(x), 34)
  expect_equal(x$form[x$tag == "v2elfrfair_osp"], "osp")
  expect_match(x$name[x$tag == "v2elsnlfc_0"], ": Rural$")
  expect_setequal(searchdem("v2elfrfair", forms = TRUE)$tag,
                  c("v2elfrfair", "v2elfrfair_osp", "v2elfrfair_ord", "v2elfrfair_mean"))
})

test_that("searches tags, names and option labels, ignoring case", {
  local_mirror()
  expect_equal(searchdem("LIBERAL")$tag, "v2x_libdem")
  # v2xel_frefair (the clean elections index) by its description
  expect_setequal(searchdem("free and fair")$tag, c("v2elfrfair", "v2elsnlfc", "v2xel_frefair"))
  expect_equal(searchdem("rural")$tag, "v2elsnlfc")      # an option label
  expect_equal(searchdem("v2elfrfair_ord")$tag, "v2elfrfair")  # a form finds its variable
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
  expect_equal(nrow(searchdem("v2elsnlfc", forms = TRUE)), 22)
  expect_equal(searchdem("v2x_libdem_all")$tag,
               unique(sub("_(osp|ord|mean)$", "", names(fetchdem("v2x_libdem_all"))[-(1:4)])))
})

test_that("an index points to its group", {
  local_mirror()
  x <- searchdem()
  expect_equal(x$group[x$tag == "v2x_libdem"], "v2x_libdem_all")
  expect_equal(x$group[x$tag == "v2xel_frefair"], "v2xel_frefair_all")
  expect_true(is.na(x$group[x$tag == "v2elfrfair"]))
  expect_true(is.na(x$forms[x$tag == "v2xel_frefair"]))
  expect_equal(searchdem("liberal")$group, "v2x_libdem_all")
  expect_message(x <- searchdem("v2x_libdem"), 'searchdem\\("v2x_libdem_all"\\)')
  expect_equal(x$tag, "v2x_libdem")
})

test_that("the tags it finds work in fetchdem()", {
  local_mirror()
  x <- fetchdem(searchdem("free and fair")$tag, start_year = 2025)
  expect_true(all(c("v2elfrfair", paste0("v2elsnlfc_", 0:21)) %in% names(x)))
})

test_that("searches and shows descriptions, shared by forms and options", {
  mirror <- local_mirror()
  edit_codebook(mirror, function(cb) {
    cb$description <- NA_character_
    cb$description[cb$cb_tag == "v2elfrfair"] <- "Whether ballot stuffing and intimidation spoiled the vote."
    cb$description[cb$cb_tag == "v2elsnlfc"] <- "Which groups are kept off the ballot."
    cb
  })
  expect_equal(searchdem("ballot stuffing")$tag, "v2elfrfair")
  expect_equal(searchdem("kept off")$tag, "v2elsnlfc")
  x <- searchdem("ballot", forms = TRUE)
  expect_setequal(x$tag, c("v2elfrfair", "v2elfrfair_osp", "v2elfrfair_ord", "v2elfrfair_mean",
                           paste0("v2elsnlfc_", 0:21)))
  expect_equal(unique(x$description[x$tag == "v2elfrfair_ord"]),
               "Whether ballot stuffing and intimidation spoiled the vote.")
})

test_that("shows each tag's codebook section and scale range", {
  local_mirror()
  x <- searchdem()
  expect_equal(x$section[x$tag == "v2x_polyarchy"], "Indices")
  expect_equal(x$section[x$tag == "v2elfrfair"], "Elections")
  expect_equal(x$section[x$tag == "v2elsnlfc"], "Elections")   # a question, from its options
  expect_equal(unlist(x[x$tag == "v2x_polyarchy", c("scale_min", "scale_max")]),
               c(scale_min = 0, scale_max = 1))
  # The main tag of an expert-coded variable is the model's estimate: no fixed range
  expect_true(is.na(x$scale_min[x$tag == "v2elfrfair"]))
  expect_true(is.na(x$scale_max[x$tag == "v2exnamhos"]))      # text
  # Each form has its own range
  f <- searchdem("v2elfrfair", forms = TRUE)
  expect_equal(f$scale_max[f$tag == "v2elfrfair_osp"], 4)
  expect_equal(f$scale_max[f$tag == "v2elfrfair_ord"], 4)
  expect_true(is.na(f$scale_max[f$tag == "v2elfrfair"]))
  expect_equal(f$section, rep("Elections", 4))
  o <- searchdem("v2elsnlfc", forms = TRUE)
  expect_true(all(o$scale_min == 0 & o$scale_max == 1))
})

test_that("versions, the old name of forms, still works, with a warning", {
  local_mirror()
  expect_warning(x <- searchdem("v2elfrfair", versions = TRUE), "now called `forms`")
  expect_equal(x, searchdem("v2elfrfair", forms = TRUE))
})

test_that("a mirror version without descriptions, sections or ranges gives NA columns", {
  mirror <- local_mirror()
  edit_codebook(mirror, function(cb) {
    cb[!names(cb) %in% c("description", "section", "scale_min", "scale_max")]
  })
  x <- searchdem()
  expect_named(x, c("tag", "name", "description", "section", "forms", "group", "scale_min",
                    "scale_max", "first_year", "last_year", "countries"))
  expect_true(all(is.na(x$description) & is.na(x$section) & is.na(x$scale_min)))
  expect_type(x$scale_max, "double")
  expect_equal(x$group[x$tag == "v2x_libdem"], "v2x_libdem_all")
  expect_equal(searchdem("LIBERAL")$tag, "v2x_libdem")
  expect_named(searchdem(forms = TRUE), c("tag", "name", "description", "section", "form", "group", "scale_min",
                    "scale_max", "first_year", "last_year", "countries"))
})

test_that("bad arguments are errors", {
  local_mirror()
  expect_error(searchdem(c("a", "b")), "one piece of text")
  expect_error(searchdem(1), "one piece of text")
  expect_error(searchdem(forms = NA), "TRUE or FALSE")
  expect_error(searchdem(version = "v15"), "isn't in the mirror")
})
