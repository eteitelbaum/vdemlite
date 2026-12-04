#!/usr/bin/env Rscript
# Build the V-Dem Parquet mirror for one V-Dem release.
#
# Usage (from the package root):
#   Rscript data-raw/mirror/build.R v16
#
# Output: data-raw/mirror/build/<version>/ (not tracked by git)
#   indicators/<folder>/<file>.parquet   one file per measure; one per question
#                                        for multiple-selection questions
#   codebook.parquet                     one row per indicator
#   groups.parquet                       group name -> indicator (fetchdem() groups)
#   countries.parquet                    one row per country
#   country_years.parquet                identifiers that change over time
#   manifest.json                        source, license, citation, files, checksums
# and data-raw/mirror/build/versions.json (versions built) and README.md (the dataset
# card, from dataset-card.md).
#
# Needs: data.table, nanoparquet, jsonlite, cli, and vdemdata at the same major
# version as the V-Dem release (its codebook supplies names and variable types).

suppressPackageStartupMessages(library(data.table))

# Settings ---------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
version <- if (length(args) >= 1) args[[1]] else "v16"

# Hugging Face dataset repo the mirror is published to (used in the dataset card)
hf_repo <- Sys.getenv("VDEM_MIRROR_REPO", "eteitelbaum/vdem-parquet")

releases <- list(
  v16 = list(
    url = "https://v-dem.net/media/datasets/V-Dem-CY-FullOthers-v16_csv.zip",
    csv = "V-Dem-CY-Full+Others-v16.csv",
    doi = "https://doi.org/10.23696/vdemds26",
    citation = paste(
      "Coppedge, Michael, John Gerring, Carl Henrik Knutsen, Staffan I. Lindberg, Jan Teorell,",
      "David Altman, Fabio Angiolillo, Michael Bernhard, Agnes Cornell, M. Steven Fish, Linnea Fox,",
      "Lisa Gastaldi, Haakon Gjerløw, Adam Glynn, Ana Good God, Allen Hicken, Katrin Kinzelbach,",
      "Joshua Krusell, Kyle L. Marquardt, Kelly McMann, Valeriya Mechkova, Juraj Medzihorsky,",
      "Anja Neundorf, Pamela Paxton, Daniel Pemstein, Josefine Pernes, Johannes von Römer,",
      "Brigitte Seim, Rachel Sigman, Svend-Erik Skaaning, Jeffrey Staton, Aksel Sundström,",
      "Marcus Tannenberg, Eitan Tzelgov, Yi-ting Wang, Tore Wig, Steven Wilson and Daniel Ziblatt.",
      "2026. \"V-Dem [Country-Year/Country-Date] Dataset v16\" Varieties of Democracy (V-Dem)",
      "Project. https://doi.org/10.23696/vdemds26."
    )
  )
)

if (!version %in% names(releases)) {
  stop("Unknown version '", version, "'. Known: ", paste(names(releases), collapse = ", "))
}
rel <- releases[[version]]

if (!file.exists("DESCRIPTION") || !dir.exists("data-raw/mirror")) {
  stop("Run this script from the vdemlite package root.")
}
root <- "data-raw/mirror"
src_dir <- file.path(root, "source")
out_root <- file.path(root, "build")
out <- file.path(out_root, version)

cb_major <- packageVersion("vdemdata")$major
if (cb_major != as.integer(sub("^v", "", version))) {
  stop("vdemdata ", packageVersion("vdemdata"), " doesn't match ", version,
       ": install the vdemdata release for this version so the codebook matches.")
}

# Identifier columns at the start of the V-Dem CSV
id_cols <- c(
  "country_name", "country_text_id", "country_id", "year", "historical_date",
  "project", "historical", "histname", "codingstart", "codingend",
  "codingstart_contemp", "codingend_contemp", "codingstart_hist", "codingend_hist",
  "gapstart1", "gapstart2", "gapstart3", "gapend1", "gapend2", "gapend3",
  "gap_index", "COWcode"
)
# V-Dem's own region codes (variable type E, but V-Dem's): go in countries.parquet
region_cols <- c("e_regionpol", "e_regiongeo", "e_regionpol_6C", "e_regionpol_7C")
aux_suffixes <- c("codelow", "codehigh", "sd", "nr")
aux_re <- paste0("_(", paste(aux_suffixes, collapse = "|"), ")$")

msg <- function(...) cat(format(Sys.time(), "%H:%M:%S"), "", ..., "\n")
sha256 <- function(f) unname(cli::hash_file_sha256(f))
md5 <- function(f) unname(tools::md5sum(f))

# 1. Source ----------------------------------------------------------------------

dir.create(src_dir, recursive = TRUE, showWarnings = FALSE)
zip_path <- file.path(src_dir, basename(rel$url))
if (!file.exists(zip_path)) {
  msg("Downloading", rel$url)
  download.file(rel$url, zip_path, mode = "wb", quiet = TRUE)
}
zip_sha <- sha256(zip_path)
msg("Source:", basename(zip_path), "sha256", zip_sha)

csv_path <- file.path(src_dir, rel$csv)
if (!file.exists(csv_path)) unzip(zip_path, files = rel$csv, exdir = src_dir)
msg("Reading", rel$csv)
dt <- fread(csv_path, showProgress = FALSE)
cn <- names(dt)
stopifnot(identical(cn[seq_along(id_cols)], id_cols))
stopifnot(!anyDuplicated(dt[, .(country_id, year)]))
msg(nrow(dt), "country-years,", ncol(dt), "columns")

# 2. Classify columns ------------------------------------------------------------

cb <- as.data.table(vdemdata::codebook)

aux_cols <- grep(aux_re, setdiff(cn, id_cols), value = TRUE)
measures <- setdiff(cn, c(id_cols, region_cols, aux_cols))

# Codebook entry for a measure: strip version suffixes until a tag matches
cb_tag_for <- function(m) {
  cands <- unique(c(
    m,
    sub("_(osp|ord|mean|mode)$", "", m),
    sub("_[0-9]+$", "", m),
    sub("_[345]C$", "", m),
    sub("_(osp|ord|mean|mode)$", "", sub("_[0-9]+$", "", m))
  ))
  hit <- cands[cands %in% cb$tag]
  if (length(hit)) hit[[1]] else NA_character_
}

info <- data.table(tag = measures)
info[, cb_tag := vapply(tag, cb_tag_for, character(1))]
info[cb, on = .(cb_tag = tag), `:=`(name = i.name, vartype = i.vartype, scale = i.scale,
                                    aggregation = i.crosscoder_aggregation,
                                    responses = i.responses)]

# Third-party "Others": every e_ variable except V-Dem's own categorized indices
info[, third_party := grepl("^e_", tag) & !grepl("^e_v2x", tag)]
odd <- info[!is.na(vartype) & third_party != (vartype == "E")]
if (nrow(odd)) {
  msg("Note: third-party rule and codebook type E disagree for:", paste(odd$tag, collapse = ", "))
}
dropped <- info[third_party == TRUE, tag]
info <- info[third_party == FALSE]
msg(length(dropped), "third-party measures left out;", nrow(info), "measures kept")

# Kind of measure, and the file it goes in
info[, question := fifelse(grepl("_[0-9]+$", tag) & !sub("_[0-9]+$", "", tag) %in% cn,
                           sub("_[0-9]+$", "", tag), NA_character_)]
info[, kind := fcase(
  !is.na(question), "option",
  grepl("_osp$", tag), "osp",
  grepl("_ord$", tag), "ord",
  grepl("_mean$", tag), "mean",
  grepl("_mode$", tag), "mode",
  grepl("_[345]C$", tag), "categorized",
  default = "main"
)]
info[, file := fifelse(is.na(question), tag, question)]
folder_for <- function(x) {
  fifelse(grepl("^e_", x), "e",
          fifelse(grepl("^v[23]x[a-z]*_", x), sub("^(v[23]x[a-z]*)_.*$", "\\1", x),
                  substr(x, 1, 4)))
}
info[, path := file.path("indicators", folder_for(file), paste0(file, ".parquet"))]

# Option labels for multiple-selection questions, from the codebook responses
option_label <- function(tag, responses) {
  if (is.na(responses)) return(NA_character_)
  n <- sub("^.*_([0-9]+)$", "\\1", tag)
  hit <- regmatches(responses, regexec(paste0("(^|\\s)", n, ":\\s*(.*?)\\s*(\\(0=No|\\[)"),
                                       responses, perl = TRUE))[[1]]
  if (length(hit)) sub("\\.$", "", trimws(hit[[3]])) else NA_character_
}
info[kind == "option", option_label := mapply(option_label, tag, responses)]
info[, responses := NULL]

# Which bounds, SD and coder count each indicator has
info[, col_codelow := fifelse(paste0(tag, "_codelow") %in% cn, paste0(tag, "_codelow"), NA_character_)]
info[, col_codehigh := fifelse(paste0(tag, "_codehigh") %in% cn, paste0(tag, "_codehigh"), NA_character_)]
info[, col_sd := fifelse(paste0(tag, "_sd") %in% cn, paste0(tag, "_sd"), NA_character_)]
# Coders: the indicator's own _nr, else the main variable's (for _osp/_ord/_mean),
# else the question's (for options)
nr_for <- function(tag, question) {
  cands <- c(paste0(tag, "_nr"), paste0(sub("_(osp|ord|mean|mode)$", "", tag), "_nr"))
  if (!is.na(question)) cands <- c(cands, paste0(question, "_nr"))
  hit <- cands[cands %in% cn]
  if (length(hit)) hit[[1]] else NA_character_
}
info[, col_nr := mapply(nr_for, tag, question)]

# Every bounds/SD/coder column must belong to a kept measure or a dropped one
used <- unique(na.omit(unlist(info[, .(col_codelow, col_codehigh, col_sd, col_nr)])))
dropped_aux <- aux_cols[sub(aux_re, "", aux_cols) %in% dropped]
unused <- setdiff(aux_cols, c(used, dropped_aux))
if (length(unused)) stop("Bounds/SD/coder columns not assigned: ", paste(unused, collapse = ", "))

# 3. Indicator files ---------------------------------------------------------------

unlink(out, recursive = TRUE)
dir.create(out, recursive = TRUE)

value_type <- function(x) {
  if (is.character(x)) "text" else if (is.integer(x)) "integer" else
    if (inherits(x, "Date")) "date" else "numeric"
}

ids <- dt[, .(country_id = as.integer(country_id), year = as.integer(year))]
file_rows <- list()
ind_rows <- list()

msg("Writing", uniqueN(info$file), "indicator files")
for (f in unique(info$file)) {
  members <- info[file == f]
  parts <- lapply(seq_len(nrow(members)), function(i) {
    m <- members[i]
    x <- copy(ids)
    x[, indicator := m$tag]
    x[, value := dt[[m$tag]]]
    for (s in aux_suffixes) {
      col <- m[[paste0("col_", s)]]
      if (!is.na(col)) set(x, j = s, value = dt[[col]])
    }
    x <- x[!is.na(value)]
    ind_rows[[m$tag]] <<- data.table(
      tag = m$tag, value_type = value_type(dt[[m$tag]]), n_obs = nrow(x),
      first_year = if (nrow(x)) min(x$year) else NA_integer_,
      last_year = if (nrow(x)) max(x$year) else NA_integer_,
      n_countries = uniqueN(x$country_id)
    )
    x
  })
  x <- rbindlist(parts, use.names = TRUE, fill = TRUE)
  keep <- intersect(c("country_id", "year", "indicator", "value", aux_suffixes), names(x))
  setcolorder(x, keep)
  setorder(x, indicator, country_id, year)
  p <- file.path(out, members$path[[1]])
  dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE)
  nanoparquet::write_parquet(x, p)
  file_rows[[f]] <- data.table(
    file = f, path = members$path[[1]], indicators = list(members$tag),
    rows = nrow(x), bytes = file.size(p), md5 = md5(p), sha256 = sha256(p)
  )
}
files <- rbindlist(file_rows)
info <- rbindlist(ind_rows)[info, on = "tag"]
empty <- info[n_obs == 0, tag]
if (length(empty)) msg("Note: indicators with no observations:", paste(empty, collapse = ", "))

# 4. Codebook ----------------------------------------------------------------------

codebook <- info[, .(
  tag, file, path, kind, question, option_label, cb_tag, name, vartype, scale,
  aggregation, value_type,
  has_hilo = !is.na(col_codelow) & !is.na(col_codehigh),
  has_sd = !is.na(col_sd), has_nr = !is.na(col_nr),
  first_year, last_year, n_countries, n_obs
)]
setorder(codebook, path, tag)
nanoparquet::write_parquet(codebook, file.path(out, "codebook.parquet"))

# 5. Groups (from the package's lookup table; v14 Structure of Aggregation) --------

load("data-raw/lookup_tbl.rda")  # lookup_tbl (from data-raw/lookup-table.qmd), in the document's order
lt <- as.data.table(lookup_tbl)
lt[, row := .I]

# Tags in lookup_tbl that don't match V-Dem's names. The document writes the options of
# "HOS removal by other" as "v2exrmhsol 2 mean" (V-Dem: v2exrmhsol_2) and gives the
# military option as 3 (it is 4); the academic freedom tag is misspelled.
tag_fixes <- c(v2exrmhsol_2_mean = "v2exrmhsol_2", v2exrmhsol_3_mean = "v2exrmhsol_3",
               v2exrmhsho_4_mean = "v2exrmhsol_4", v2cacadfree = "v2caacadfree")
lt[tag %in% names(tag_fixes), tag := tag_fixes[tag]]

# Group tags known not to be in V-Dem's dataset: steps in computing the Regimes of the
# World index, and the third-party background variables (left out of the mirror).
# Any other group tag missing from the version is an error.
known_missing <- c("v2elfrfair_osp_leg", "v2elfrfair_osp_ex", "v2elmulpar_osp_leg",
                   "v2elmulpar_osp_ex")
background <- lt[addl_category == "background", tag]

# In lookup_tbl the level column also holds the topic names (e.g. "civic_space"),
# which duplicate addl_category ("civic space"). Keep only the four real levels
# under level, and each topic once, spelled with underscores.
levels_real <- c("high_level", "mid_level", "lower_level", "indicator")
other_levels <- setdiff(unique(na.omit(lt$level)), levels_real)
topics <- gsub(" ", "_", unique(na.omit(lt$addl_category)))
if (!all(other_levels %in% topics)) {
  stop("level values that are neither levels nor topics: ",
       paste(setdiff(other_levels, topics), collapse = ", "))
}

# Mid-level indices (the components of the big five, such as the liberal component
# index): lookup_tbl has no group for them, but the document lists each one's
# components below it, down to the next index at its level or above. Left out:
# v2x_polyarchy (listed as a mid-level part of the other big five; it has its own
# group) and v2x_api and v2x_mpi (the two halves of v2x_polyarchy, built from its
# components; listed one after the other, so the rule can't tell their parts apart).
ends <- lt[level %in% c("high_level", "mid_level") | part != "part_1" |
             !level %in% levels_real, row]
mid <- lt[level == "mid_level" & part == "part_1" &
            !tag %in% c(lt[level == "high_level", tag], "v2x_api", "v2x_mpi")]
mid_groups <- rbindlist(lapply(seq_len(nrow(mid)), function(k) {
  r <- mid$row[k]
  end <- min(c(ends[ends > r], nrow(lt) + 1L))
  if (end == r + 1L) stop("No components listed under mid-level index ", mid$tag[k])
  data.table(group = paste0(mid$tag[k], "_all"), group_type = "mid_level_index",
             tag = c(mid$tag[k], lt[row > r & row < end, tag]))
}))

groups <- unique(rbindlist(list(
  lt[!is.na(big_5), .(group = big_5, group_type = "big_5", tag)],
  lt[level %in% levels_real, .(group = level, group_type = "level", tag)],
  lt[!is.na(hl_category), .(group = hl_category, group_type = "high_level_index", tag)],
  # v2x_liberal_all in lookup_tbl holds only v2x_liberal (from the Regimes of the World
  # part); the mid-level group replaces it
  lt[!is.na(ll_category) & !ll_category %in% mid_groups$group,
     .(group = ll_category, group_type = "lower_level_index", tag)],
  mid_groups,
  lt[!is.na(addl_category), .(group = gsub(" ", "_", addl_category), group_type = "topic", tag)]
)))
# A question name stands for all its options
groups[tag %in% codebook$question, tag_type := "question"]
groups[tag %in% codebook$tag, tag_type := "indicator"]
missing_tags <- sort(unique(groups[is.na(tag_type), tag]))
unexpected <- setdiff(missing_tags, c(known_missing, background))
if (length(unexpected)) {
  stop("Group tags not in ", version, ": ", paste(unexpected, collapse = ", "),
       ". Fix them in tag_fixes, or add them to known_missing if V-Dem dropped them.")
}
if (length(missing_tags)) {
  msg(length(missing_tags), "group tags not in", version, "(known: RoW steps, background) left out")
}
groups <- groups[!is.na(tag_type)]
setorder(groups, group_type, group, tag)
nanoparquet::write_parquet(groups, file.path(out, "groups.parquet"))

# 6. Countries ---------------------------------------------------------------------

constant <- c("country_text_id", "country_name", "historical", "codingstart", "codingend",
              "codingstart_contemp", "codingend_contemp", "codingstart_hist",
              "codingend_hist", "gapstart1", "gapstart2", "gapstart3", "gapend1",
              "gapend2", "gapend3", region_cols)
check <- dt[, lapply(.SD, uniqueN), by = country_id, .SDcols = constant]
varying <- constant[vapply(constant, function(v) any(check[[v]] > 1), logical(1))]
if (length(varying)) stop("Expected constant within country, but vary: ", paste(varying, collapse = ", "))
countries <- dt[, c(lapply(.SD, `[`, 1), list(first_year = min(year), last_year = max(year))),
                by = country_id, .SDcols = constant]
countries[, country_id := as.integer(country_id)]
setorder(countries, country_id)
nanoparquet::write_parquet(countries, file.path(out, "countries.parquet"))

country_years <- dt[, .(country_id = as.integer(country_id), year = as.integer(year),
                        historical_date = as.Date(historical_date), project, histname,
                        gap_index, COWcode)]
setorder(country_years, country_id, year)
nanoparquet::write_parquet(country_years, file.path(out, "country_years.parquet"))

# 7. Manifest and versions.json -------------------------------------------------------

table_entry <- function(name) {
  p <- file.path(out, paste0(name, ".parquet"))
  list(path = paste0(name, ".parquet"), bytes = file.size(p), md5 = md5(p), sha256 = sha256(p))
}
git_commit <- tryCatch(system("git describe --always --dirty", intern = TRUE), error = function(e) NA)
if (grepl("-dirty$", git_commit)) msg("Warning: uncommitted changes; the manifest records", git_commit)

manifest <- list(
  dataset = "V-Dem Country-Year: V-Dem Full+Others",
  version = version,
  unofficial = TRUE,
  description = paste(
    "Unofficial mirror of the V-Dem Country-Year dataset, reshaped to one long Parquet file",
    "per measure (one per question for multiple-selection questions). Values are unchanged.",
    "Third-party 'Others' variables (codebook type E, e.g. Freedom House, Polity, World Bank)",
    "are left out; V-Dem's region codes are in countries.parquet."
  ),
  license = "CC BY-SA 4.0",
  license_url = "https://creativecommons.org/licenses/by-sa/4.0/",
  citation = rel$citation,
  doi = rel$doi,
  source = list(url = rel$url, file = basename(rel$url), sha256 = zip_sha, csv = rel$csv),
  build = list(
    date = format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z"),
    script = "data-raw/mirror/build.R",
    git_commit = git_commit,
    r = R.version.string,
    nanoparquet = as.character(packageVersion("nanoparquet")),
    data_table = as.character(packageVersion("data.table")),
    codebook = paste("vdemdata", packageVersion("vdemdata")),
    groups = "vdemlite lookup_tbl (V-Dem Structure of Aggregation v14), with mid-level groups and tag fixes"
  ),
  counts = list(
    country_years = nrow(dt), countries = nrow(countries),
    indicators = nrow(codebook), files = nrow(files),
    third_party_left_out = length(dropped)
  ),
  tables = lapply(setNames(nm = c("codebook", "groups", "countries", "country_years")), table_entry),
  files = lapply(seq_len(nrow(files)), function(i) {
    r <- files[i]
    list(file = r$file, path = r$path, indicators = I(r$indicators[[1]]),
         rows = r$rows, bytes = r$bytes, md5 = r$md5, sha256 = r$sha256)
  })
)
jsonlite::write_json(manifest, file.path(out, "manifest.json"),
                     auto_unbox = TRUE, pretty = TRUE, digits = NA)

versions_path <- file.path(out_root, "versions.json")
versions <- if (file.exists(versions_path)) {
  jsonlite::read_json(versions_path, simplifyVector = FALSE)$versions
} else list()
names(versions) <- vapply(versions, function(v) v$version, character(1))
versions[[version]] <- list(version = version, path = paste0(version, "/"),
                            built = format(Sys.Date()))
nums <- as.integer(sub("^v", "", names(versions)))
versions <- versions[order(nums)]
jsonlite::write_json(
  list(latest = names(versions)[[length(versions)]], versions = unname(versions)),
  versions_path, auto_unbox = TRUE, pretty = TRUE
)

# Dataset card (README.md at the top of the Hugging Face repo)
card <- readLines(file.path(root, "dataset-card.md"), encoding = "UTF-8")
card <- gsub("{{repo}}", hf_repo, card, fixed = TRUE)
card <- gsub("{{latest}}", names(versions)[[length(versions)]], card, fixed = TRUE)
writeLines(card, file.path(out_root, "README.md"), useBytes = TRUE)
if (grepl("^USERNAME/", hf_repo)) msg("Note: set VDEM_MIRROR_REPO to fill in the repo name in README.md")

total_mb <- (sum(files$bytes) + sum(vapply(manifest$tables, `[[`, numeric(1), "bytes"))) / 1e6
msg("Done:", nrow(codebook), "indicators in", nrow(files), "files,",
    sprintf("%.1f MB", total_mb), "->", out)
