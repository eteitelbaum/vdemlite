# Point the package at a copy of the mirror sample and an empty cache, for one test.
# Returns the copy's folder, so a test can change or break files in it.
local_mirror <- function(env = parent.frame()) {
  root <- withr::local_tempdir(.local_envir = env)
  file.copy(system.file("extdata", "mirror-sample", package = "vdemlite"), root,
            recursive = TRUE)
  mirror <- file.path(root, "mirror-sample")
  withr::local_options(
    vdemlite.mirror = mirror,
    vdemlite.cache = file.path(root, "cache"),
    .local_envir = env
  )
  withr::local_envvar(HF_TOKEN = NA, .local_envir = env)
  mirror
}

# Change the codebook in a test's copy of the mirror sample (from local_mirror()), and
# its checksum in the manifest.
edit_codebook <- function(mirror, f, version = "v16") {
  path <- file.path(mirror, version, "codebook.parquet")
  nanoparquet::write_parquet(f(nanoparquet::read_parquet(path)), path)
  manifest <- file.path(mirror, version, "manifest.json")
  m <- jsonlite::read_json(manifest)
  m$tables$codebook$bytes <- file.size(path)
  m$tables$codebook$md5 <- unname(tools::md5sum(path))
  jsonlite::write_json(m, manifest, auto_unbox = TRUE, digits = NA)
}
