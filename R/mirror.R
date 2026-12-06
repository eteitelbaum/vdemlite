# Getting files from the V-Dem Parquet mirror.
#
# The mirror (see data-raw/mirror/) has one folder per V-Dem version, each with a
# manifest.json listing every file with its size and checksums. Files are downloaded
# once into a cache folder on the user's computer and read from there afterwards.
# A version's files don't change once published, except to fix an error: versions.json
# gives each manifest's checksum, and a changed manifest replaces the cached one along
# with the cached files it changed (see update_manifest()).
#
# Options (mostly for development and tests):
#   vdemlite.mirror  where the mirror is: a URL, or a local folder. Default: Hugging Face.
#   vdemlite.cache   where downloads are kept. Default: tools::R_user_dir("vdemlite", "cache"),
#                    or a temporary folder if that can't be written (cache_root()).

default_mirror <- "https://huggingface.co/datasets/eteitelbaum/vdem-parquet/resolve/main"

# Per-session store: versions list, manifests and tables already read.
.session <- new.env(parent = emptyenv())

mirror_url <- function() {
  url <- getOption("vdemlite.mirror", default_mirror)
  if (!grepl("^[A-Za-z]+://", url)) {
    # A local folder: curl reads it through a file:// URL, so tests use the same code
    path <- normalizePath(url, winslash = "/", mustWork = TRUE)
    if (!startsWith(path, "/")) path <- paste0("/", path)  # Windows: file:///C:/...
    url <- paste0("file://", path)
  }
  sub("/+$", "", url)
}

cache_dir <- function(...) file.path(cache_root(), ...)

# The download folder: the option or the standard user folder, or, if that can't be
# written (a read-only home folder on some servers), a temporary folder for the session.
.cache <- new.env(parent = emptyenv())
cache_root <- function() {
  root <- getOption("vdemlite.cache", tools::R_user_dir("vdemlite", "cache"))
  if (!identical(.cache$root, root)) {
    .cache$root <- root
    .cache$use <- root
    if (!writable_dir(root)) {
      .cache$use <- file.path(tempdir(), "vdemlite-cache")
      message(sprintf(paste0(
        "vdemlite can't write to its download folder (%s), so it is using a temporary ",
        "folder for this session. To keep downloads between sessions, set ",
        "options(vdemlite.cache = \"<a folder you can write to>\")."), root))
    }
  }
  .cache$use
}

writable_dir <- function(dir) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  if (!dir.exists(dir)) return(FALSE)
  f <- tempfile(tmpdir = dir)
  ok <- suppressWarnings(file.create(f))
  unlink(f)
  ok
}

# The session store belongs to one mirror and one cache; start afresh if either changes.
session <- function() {
  key <- paste(mirror_url(), cache_dir())
  if (!identical(.session$key, key)) {
    rm(list = ls(.session, all.names = TRUE), envir = .session)
    .session$key <- key
  }
  .session
}

# Downloading -----------------------------------------------------------------------

# Send a Hugging Face token if the user has set one: it raises the rate limit, and
# gives access to a private mirror (option vdemlite.mirror). Sent only to huggingface.co.
auth_header <- function(urls) {
  token <- Sys.getenv("HF_TOKEN")
  if (!nzchar(token) || !all(grepl("^https://huggingface\\.co/", urls))) return(character())
  paste("Authorization: Bearer", token)
}

# Seconds to wait after HTTP 429, from the Retry-After or RateLimit header ("...;t=55").
retry_wait <- function(headers) {
  h <- tolower(unlist(headers))
  secs <- c(
    suppressWarnings(as.numeric(sub("^retry-after:\\s*", "", grep("^retry-after:", h, value = TRUE)))),
    suppressWarnings(as.numeric(sub(".*;\\s*t=([0-9]+).*", "\\1", grep("^ratelimit:.*t=", h, value = TRUE))))
  )
  secs <- secs[!is.na(secs)]
  min(if (length(secs)) max(secs) + 1 else 30, 300)
}

# Download urls to dest (in parallel), checking each file's MD5 when md5 is given.
# A file is written under a temporary name and renamed only once it checks out, so the
# cache never holds a partial or wrong file. Failed files are tried again (after waiting,
# if the server says too many requests); then it's an error.
download_files <- function(urls, dest, md5 = NULL, tries = 3) {
  for (d in unique(dirname(dest))) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  part <- paste0(dest, ".part")
  todo <- seq_along(urls)
  for (attempt in seq_len(tries)) {
    # Give up on a connection that can't be made in 30 seconds, or on a download that
    # stalls (under 100 bytes a second for a minute), rather than hang
    args <- list(urls[todo], part[todo], progress = FALSE, connecttimeout = 30,
                 low_speed_limit = 100, low_speed_time = 60)
    header <- auth_header(urls[todo])
    if (length(header)) args$httpheader <- header
    res <- do.call(curl::multi_download, args)
    status <- res$status_code
    ok <- res$success & status %in% c(0L, 200L)  # 0: file:// URLs
    bad_md5 <- rep(FALSE, length(todo))
    if (!is.null(md5) && any(ok)) {
      got <- unname(tools::md5sum(part[todo][ok]))
      bad_md5[ok] <- got != md5[todo][ok]
      ok <- ok & !bad_md5
    }
    file.rename(part[todo][ok], dest[todo][ok])
    unlink(part[todo][!ok])
    if (all(ok)) return(invisible(dest))

    failed <- !ok
    res <- res[failed, , drop = FALSE]
    bad_md5 <- bad_md5[failed]
    todo <- todo[failed]
    if (attempt == tries || all(res$status_code %in% c(401L, 403L, 404L))) break
    if (any(res$status_code == 429L)) {
      wait <- retry_wait(res$headers[res$status_code == 429L])
      message(sprintf("The V-Dem mirror is limiting requests; waiting %d seconds.", wait))
      Sys.sleep(wait)
    }
  }
  stop(download_error(res, bad_md5, urls[todo]), call. = FALSE)
}

download_error <- function(res, bad_md5, urls) {
  n <- length(urls)
  what <- if (n == 1) basename(urls) else sprintf("%d files (first: %s)", n, basename(urls[1]))
  status <- res$status_code[1]
  why <- if (bad_md5[1]) {
    "The downloaded file didn't match its checksum, so it was discarded."
  } else if (status %in% c(401L, 403L)) {
    paste0("The mirror refused access (HTTP ", status, "). For a private mirror, set the ",
           "HF_TOKEN environment variable to a Hugging Face token with access.")
  } else if (status == 404L) {
    "The mirror has no such file (HTTP 404)."
  } else if (status == 429L) {
    "The mirror is limiting requests (HTTP 429). Wait a few minutes and try again."
  } else if (!is.na(res$error[1])) {
    paste("Is the internet connection working?", res$error[1])
  } else {
    paste0("HTTP status ", status, ".")
  }
  paste0("Couldn't download ", what, " from the V-Dem mirror.\n", why)
}

# Versions --------------------------------------------------------------------------

# The mirror's versions.json, downloaded once a session (it changes when a version is
# added). Offline, the copy from an earlier session is used.
mirror_versions <- function() {
  s <- session()
  if (is.null(s$versions)) {
    f <- cache_dir("versions.json")
    got <- tryCatch(download_files(paste0(mirror_url(), "/versions.json"), f), error = identity)
    if (inherits(got, "error")) {
      if (!file.exists(f)) {
        stop("Can't find out which V-Dem versions the mirror has.\n", conditionMessage(got),
             call. = FALSE)
      }
      message("Can't reach the V-Dem mirror; using its list of versions from an earlier session.")
    }
    s$versions <- jsonlite::read_json(f, simplifyVector = TRUE)
  }
  s$versions
}

# "latest", "v16", "16" or 16 -> "v16", checked against the mirror.
resolve_version <- function(version = "latest") {
  if (length(version) != 1 || is.na(version) || !(is.character(version) || is.numeric(version))) {
    stop('`version` must be a single version, such as "latest" or "v16".', call. = FALSE)
  }
  v <- mirror_versions()
  if (identical(version, "latest")) return(v$latest)
  version <- sub("^([0-9])", "v\\1", as.character(version))
  available <- v$versions$version
  if (!version %in% available) {
    stop(sprintf('V-Dem version "%s" isn\'t in the mirror. Available: %s (latest: %s).',
                 version, paste(available, collapse = ", "), v$latest), call. = FALSE)
  }
  version
}

# Manifest --------------------------------------------------------------------------

# A version's manifest, with two lookup tables added:
#   $index: one row per file (tables and indicator files): path, bytes, md5
#   $indicators: one row per indicator: indicator, path
mirror_manifest <- function(version) {
  s <- session()
  key <- paste0("manifest_", version)
  if (is.null(s[[key]])) {
    f <- cache_dir(version, "manifest.json")
    url <- paste(mirror_url(), version, "manifest.json", sep = "/")
    if (!file.exists(f)) {
      download_files(url, f)
    } else if (manifest_changed(f, version)) {
      update_manifest(f, url, version)
    }
    m <- jsonlite::read_json(f, simplifyVector = FALSE)
    m$index <- manifest_index(m)
    m$indicators <- data.frame(
      indicator = unlist(lapply(m$files, function(e) unlist(e$indicators))),
      path = rep(vapply(m$files, `[[`, "", "path"), vapply(m$files, function(e) length(e$indicators), 0L))
    )
    s[[key]] <- m
  }
  s[[key]]
}

manifest_index <- function(m) {
  entries <- c(unname(m$tables), m$files)
  data.frame(
    path = vapply(entries, `[[`, "", "path"),
    bytes = vapply(entries, function(e) as.numeric(e$bytes), 0),
    md5 = vapply(entries, `[[`, "", "md5")
  )
}

# A version's files don't change once published, except to fix an error; then the
# mirror's versions.json gives the new manifest's checksum. Is the cached manifest an
# older one?
manifest_changed <- function(f, version) {
  v <- mirror_versions()$versions
  want <- if (!is.null(v$manifest_md5)) v$manifest_md5[v$version == version]
  length(want) == 1 && !is.na(want) && !identical(unname(tools::md5sum(f)), want)
}

# Get a version's new manifest, and delete cached files that it changed or dropped (they
# are downloaded again when needed). Offline, the cached manifest is kept.
update_manifest <- function(f, url, version) {
  new <- paste0(f, ".new")
  got <- tryCatch(download_files(url, new), error = identity)
  if (inherits(got, "error")) {
    message("Can't reach the V-Dem mirror to update the ", version, " file list; using the cached one.")
    return(invisible())
  }
  old <- manifest_index(jsonlite::read_json(f, simplifyVector = FALSE))
  now <- manifest_index(jsonlite::read_json(new, simplifyVector = FALSE))
  stale <- old$path[!paste(old$path, old$md5) %in% paste(now$path, now$md5)]
  unlink(cache_dir(version, stale))
  unlink(f)
  file.rename(new, f)
  invisible()
}

# Files -----------------------------------------------------------------------------

# Make sure the files at these manifest paths are in the cache (downloading any that
# aren't, or whose size is wrong), and return their local paths.
mirror_files <- function(paths, version) {
  m <- mirror_manifest(version)
  i <- match(paths, m$index$path)
  if (anyNA(i)) stop("Not in the ", version, " manifest: ", paste(paths[is.na(i)], collapse = ", "))
  local <- cache_dir(version, paths)
  size <- file.size(local)
  need <- is.na(size) | size != m$index$bytes[i]
  if (any(need)) {
    unlink(local[need])  # a cached file of the wrong size is no use, even if the download fails
    if (sum(need) > 20) {
      message(sprintf("Downloading %d files (%.1f MB) from the V-Dem mirror (%s)...",
                      sum(need), sum(m$index$bytes[i][need]) / 1e6, version))
    }
    download_files(paste(mirror_url(), version, paths[need], sep = "/"), local[need],
                   m$index$md5[i][need])
  }
  local
}

read_file <- function(path) {
  x <- nanoparquet::read_parquet(path)
  class(x) <- "data.frame"
  x
}

# One of the version's tables (codebook, groups, countries, country_years), read once
# a session.
mirror_table <- function(name, version) {
  s <- session()
  key <- paste0(name, "_", version)
  if (is.null(s[[key]])) {
    s[[key]] <- read_file(mirror_files(paste0(name, ".parquet"), version))
  }
  s[[key]]
}

# Indicator files for these tags, stacked into one long data frame (country_id, year,
# indicator, value, and codelow, codehigh, sd, nr where a file has them; a column a file
# lacks is NA for its rows). Tags must be in the manifest: fetchdem() checks first.
mirror_indicators <- function(tags, version) {
  m <- mirror_manifest(version)
  paths <- unique(m$indicators$path[m$indicators$indicator %in% tags])
  parts <- lapply(mirror_files(paths, version), function(f) {
    x <- read_file(f)
    keep <- x$indicator %in% tags
    if (all(keep)) x else rows(x, keep)
  })
  cols <- unique(unlist(lapply(parts, names)))
  cols <- c(intersect(column_order, cols), setdiff(cols, column_order))
  out <- lapply(stats::setNames(cols, cols), function(col) {
    unlist(lapply(parts, function(x) if (is.null(x[[col]])) rep(NA, nrow(x)) else x[[col]]),
           use.names = FALSE)
  })
  new_df(out)
}

column_order <- c("country_id", "year", "indicator", "value", "codelow", "codehigh", "sd", "nr")

# Data frames without row names. Subsetting the columns directly is much faster than
# `[.data.frame` on millions of rows (a large group of indicators).
new_df <- function(cols) {
  n <- if (length(cols)) length(cols[[1]]) else 0L
  structure(cols, class = "data.frame", row.names = c(NA_integer_, -n))
}

rows <- function(x, i) new_df(lapply(x, `[`, i))

# Clearing the cache ------------------------------------------------------------------

#' Delete downloaded V-Dem files
#'
#' `fetchdem()` keeps the files it downloads from the V-Dem mirror on your computer, so
#' each indicator is downloaded only once. `cleardem()` deletes them: all of them, or
#' those of one V-Dem version. They are downloaded again when next needed.
#'
#' The files are kept in the folder given by `tools::R_user_dir("vdemlite", "cache")`.
#' To keep them somewhere else, set `options(vdemlite.cache = "<folder>")`. If the folder
#' can't be written (on some servers), vdemlite says so and uses a temporary folder for
#' the session.
#'
#' @param version A V-Dem version (`"v14"`, `"v15"` or `"v16"`), or `NULL` (the
#'   default) for all versions.
#' @return The folder that was cleared, invisibly.
#' @examples
#' \dontrun{
#' cleardem()        # everything
#' cleardem("v16")   # one version
#' }
#' @export
cleardem <- function(version = NULL) {
  target <- if (is.null(version)) cache_dir() else cache_dir(sub("^([0-9])", "v\\1", version))
  rm(list = ls(.session, all.names = TRUE), envir = .session)
  if (!dir.exists(target)) {
    message("No downloaded V-Dem files to delete.")
    return(invisible(target))
  }
  files <- list.files(target, recursive = TRUE, full.names = TRUE)
  mb <- sum(file.size(files)) / 1e6
  unlink(target, recursive = TRUE)
  message(sprintf("Deleted %d downloaded V-Dem files (%.1f MB).", length(files), mb))
  invisible(target)
}
