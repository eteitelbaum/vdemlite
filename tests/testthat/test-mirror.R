test_that("versions resolve, and an unknown one lists what's available", {
  local_mirror()
  expect_equal(resolve_version("latest"), "v16")
  expect_equal(resolve_version("v16"), "v16")
  expect_equal(resolve_version("16"), "v16")
  expect_equal(resolve_version(16), "v16")
  expect_error(resolve_version("v15"), "Available: v16")
  expect_error(resolve_version(c("v15", "v16")), "single version")
  expect_error(resolve_version(NA), "single version")
})

test_that("indicator files are downloaded, checked and stacked", {
  local_mirror()
  x <- mirror_indicators(c("v2x_polyarchy", "v2elsnlfc_0", "v2elsnlfc_1", "v2elfrfair_osp"), "v16")
  expect_setequal(unique(x$indicator), c("v2x_polyarchy", "v2elsnlfc_0", "v2elsnlfc_1", "v2elfrfair_osp"))
  expect_equal(names(x)[1:4], c("country_id", "year", "indicator", "value"))
  expect_true(all(c("codelow", "codehigh", "sd", "nr") %in% names(x)))
  # columns a file lacks are NA for its rows; _osp files carry the main variable's nr
  # (V-Dem records nr only in years that were coded, so some rows have none)
  expect_true(all(is.na(x$nr[x$indicator == "v2x_polyarchy"])))
  expect_true(any(!is.na(x$nr[x$indicator == "v2elfrfair_osp"])))
  expect_identical(class(x), "data.frame")
})

test_that("cached files are reused, and a damaged one is downloaded again", {
  mirror <- local_mirror()
  path <- "indicators/v2x/v2x_polyarchy.parquet"
  local <- mirror_files(path, "v16")
  expect_true(file.exists(local))

  # Reused: even if the mirror's copy goes away, the cached one is read
  unlink(file.path(mirror, "v16", path))
  expect_equal(mirror_files(path, "v16"), local)

  # A cached file of the wrong size is replaced (here it fails, as the mirror's copy is gone)
  writeLines("junk", local)
  expect_error(mirror_files(path, "v16"), "Couldn't download v2x_polyarchy.parquet")
  expect_false(file.exists(local))
  expect_false(file.exists(paste0(local, ".part")))
})

test_that("a file that doesn't match its checksum is discarded with an error", {
  mirror <- local_mirror()
  path <- "indicators/v2x/v2x_libdem.parquet"
  writeLines("not parquet", file.path(mirror, "v16", path))
  expect_error(mirror_files(path, "v16"), "didn't match its checksum")
  expect_false(file.exists(cache_dir("v16", path)))
})

test_that("a republished version replaces the cached files it changed", {
  mirror <- local_mirror()
  groups <- mirror_table("groups", "v16")
  kept <- mirror_files("indicators/v2x/v2x_polyarchy.parquet", "v16")

  # The mirror fixes the groups: a new groups.parquet, manifest and versions.json
  v16 <- file.path(mirror, "v16")
  nanoparquet::write_parquet(groups[1:3, ], file.path(v16, "groups.parquet"))
  m <- jsonlite::read_json(file.path(v16, "manifest.json"))
  m$tables$groups$bytes <- file.size(file.path(v16, "groups.parquet"))
  m$tables$groups$md5 <- unname(tools::md5sum(file.path(v16, "groups.parquet")))
  jsonlite::write_json(m, file.path(v16, "manifest.json"), auto_unbox = TRUE, digits = NA)
  v <- jsonlite::read_json(file.path(mirror, "versions.json"))
  v$versions[[1]]$manifest_md5 <- unname(tools::md5sum(file.path(v16, "manifest.json")))
  jsonlite::write_json(v, file.path(mirror, "versions.json"), auto_unbox = TRUE)

  rm(list = ls(.session, all.names = TRUE), envir = .session)  # a new R session
  expect_equal(nrow(mirror_table("groups", "v16")), 3)
  expect_true(file.exists(kept))  # files the fix didn't change stay cached
})

test_that("offline, the versions from an earlier session are used", {
  mirror <- local_mirror()
  expect_equal(resolve_version(), "v16")
  unlink(mirror, recursive = TRUE)
  withr::local_options(vdemlite.mirror = paste0("file://", mirror))
  rm(list = ls(.session, all.names = TRUE), envir = .session)  # a new R session
  expect_message(v <- resolve_version(), "earlier session")
  expect_equal(v, "v16")
})

test_that("no mirror and nothing cached is a clear error", {
  mirror <- local_mirror()
  withr::local_options(vdemlite.mirror = paste0("file://", mirror, "-missing"))
  expect_error(resolve_version(), "Can't find out which V-Dem versions")
})

test_that("tables are read once a session", {
  local_mirror()
  cb <- mirror_table("codebook", "v16")
  expect_true(all(c("tag", "path", "kind") %in% names(cb)))
  unlink(cache_dir("v16", "codebook.parquet"))
  expect_identical(mirror_table("codebook", "v16"), cb)
})

test_that("the token is sent only to Hugging Face", {
  withr::local_envvar(HF_TOKEN = "abc")
  expect_equal(auth_header("https://huggingface.co/datasets/x/resolve/main/a"), "Authorization: Bearer abc")
  expect_length(auth_header("https://example.org/a"), 0)
  expect_length(auth_header("file:///tmp/a"), 0)
  withr::local_envvar(HF_TOKEN = NA)
  expect_length(auth_header("https://huggingface.co/a"), 0)
})

test_that("rate-limit waits come from the headers, within limits", {
  expect_equal(retry_wait(list(c("HTTP/2 429", "retry-after: 12"))), 13)
  expect_equal(retry_wait(list(c("HTTP/2 429", 'RateLimit: "api";r=0;t=55'))), 56)
  expect_equal(retry_wait(list("HTTP/2 429")), 30)
  expect_equal(retry_wait(list("retry-after: 9999")), 300)
})

test_that("cleardem() deletes one version or everything", {
  local_mirror()
  resolve_version()  # downloads versions.json
  mirror_files("indicators/v2x/v2x_polyarchy.parquet", "v16")
  expect_message(cleardem("v16"), "Deleted 2 downloaded V-Dem files")
  expect_false(dir.exists(cache_dir("v16")))
  expect_true(file.exists(cache_dir("versions.json")))
  expect_message(cleardem(), "Deleted 1 downloaded")
  expect_message(cleardem(), "No downloaded V-Dem files")
})

test_that("a download folder that can't be written falls back to a temporary one", {
  mirror <- local_mirror()
  # A folder inside a file can't be created, on every system
  blocker <- withr::local_tempfile()
  writeLines("", blocker)
  withr::local_options(vdemlite.cache = file.path(blocker, "cache"))
  expect_message(x <- fetchdem("v2x_polyarchy", countries = "SWE", start_year = 2020),
                 "can't write to its download folder")
  expect_gt(nrow(x), 0)
  expect_equal(cache_root(), file.path(tempdir(), "vdemlite-cache"))
  expect_no_message(fetchdem("v2x_libdem", countries = "SWE", start_year = 2020))  # says it once
})
