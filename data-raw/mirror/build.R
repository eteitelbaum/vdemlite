#!/usr/bin/env Rscript
# Build the V-Dem Parquet mirror for one V-Dem release.
#
# Usage (from the package root):
#   Rscript data-raw/mirror/build.R v16
#
# Output: data-raw/mirror/build/<version>/ (not tracked by git)
#   indicators/<folder>/<file>.parquet   one file per measure; one per question
#                                        for multiple-selection questions
#   codebook.parquet                     one row per indicator, with its codebook section
#                                        and the lowest and highest possible values
#   groups.parquet                       group name -> indicator (fetchdem() groups)
#   countries.parquet                    one row per country
#   country_years.parquet                identifiers that change over time
#   manifest.json                        source, license, citation, files, checksums
# and data-raw/mirror/build/versions.json (versions built) and README.md (the dataset
# card, from dataset-card.md).
#
# Needs: data.table, nanoparquet, jsonlite, cli, vdemdata at the same major version as
# the V-Dem release (its codebook supplies names and variable types), and poppler's
# pdftotext (to read the Structure of Aggregation for the groups, and the codebook PDF's
# table of contents for the sections).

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
    # The version's Structure of Aggregation, for the groups
    soa = list(url = "https://www.v-dem.net/documents/73/structureofaggregation_v16.pdf",
               sha256 = "9e9ad99859e9dc97899cceec31c2d991f5362e0f11fa6799a1a1f30e3e6f086c"),
    # The version's codebook, for each variable's section
    codebook = list(url = "https://www.v-dem.net/documents/70/codebook_v16.pdf",
                    sha256 = "d3c4130e1042b0ab37365658d7444444cdc5847fc8d9491cf5e08d5ffd4ac8d4"),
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
  ),
  v15 = list(
    url = "https://v-dem.net/media/datasets/V-Dem-CY-FullOthers-v15_csv.zip",
    csv = "V-Dem-CY-Full+Others-v15.csv",
    doi = "https://doi.org/10.23696/vdemds25",
    soa = list(url = "https://www.v-dem.net/documents/57/structureofaggregation.pdf",
               sha256 = "6763fa948fdb9dce6b6f2bcad40d6494c4b2af140f1a8c8bfbcca7bd06504442"),
    codebook = list(url = "https://www.v-dem.net/documents/55/codebook.pdf",
                    sha256 = "2cc3da9b641bbca47d75524555c3631bc4585d18d61cbb003061a0aad4863175"),
    citation = paste(
      "Coppedge, Michael, John Gerring, Carl Henrik Knutsen, Staffan I. Lindberg, Jan Teorell,",
      "David Altman, Fabio Angiolillo, Michael Bernhard, Agnes Cornell, M. Steven Fish, Linnea Fox,",
      "Lisa Gastaldi, Haakon Gjerløw, Adam Glynn, Ana Good God, Sandra Grahn, Allen Hicken,",
      "Katrin Kinzelbach, Joshua Krusell, Kyle L. Marquardt, Kelly McMann, Valeriya Mechkova,",
      "Juraj Medzihorsky, Natalia Natsika, Anja Neundorf, Pamela Paxton, Daniel Pemstein,",
      "Johannes von Römer, Brigitte Seim, Rachel Sigman, Svend-Erik Skaaning, Jeffrey Staton,",
      "Aksel Sundström, Marcus Tannenberg, Eitan Tzelgov, Yi-ting Wang, Felix Wiebrecht, Tore Wig,",
      "Steven Wilson and Daniel Ziblatt. 2025. \"V-Dem [Country-Year/Country-Date] Dataset v15\"",
      "Varieties of Democracy (V-Dem) Project. https://doi.org/10.23696/vdemds25."
    )
  ),
  v14 = list(
    url = "https://v-dem.net/media/datasets/V-Dem-CY-FullOthers-v14_csv.zip",
    csv = "V-Dem-CY-Full+Others-v14.csv",
    doi = "https://doi.org/10.23696/mcwt-fr58",
    soa = list(url = "https://v-dem.net/documents/41/v-dem_structureofaggregation_v14.pdf",
               sha256 = "5e348fc82cdae5f749330fdf258c03512efc98c7aef87a00e4c1615c52ea6161"),
    codebook = list(url = "https://www.v-dem.net/documents/38/V-Dem_Codebook_v14.pdf",
                    sha256 = "d1e2436e63d0cf3b26a00271a0243ec50c9f869430628a51246dd775def7ff6a"),
    citation = paste(
      "Coppedge, Michael, John Gerring, Carl Henrik Knutsen, Staffan I. Lindberg, Jan Teorell,",
      "David Altman, Fabio Angiolillo, Michael Bernhard, Cecilia Borella, Agnes Cornell,",
      "M. Steven Fish, Linnea Fox, Lisa Gastaldi, Haakon Gjerløw, Adam Glynn, Ana Good God,",
      "Sandra Grahn, Allen Hicken, Katrin Kinzelbach, Joshua Krusell, Kyle L. Marquardt,",
      "Kelly McMann, Valeriya Mechkova, Juraj Medzihorsky, Natalia Natsika, Anja Neundorf,",
      "Pamela Paxton, Daniel Pemstein, Josefine Pernes, Oskar Rydén, Johannes von Römer,",
      "Brigitte Seim, Rachel Sigman, Svend-Erik Skaaning, Jeffrey Staton, Aksel Sundström,",
      "Eitan Tzelgov, Yi-ting Wang, Tore Wig, Steven Wilson and Daniel Ziblatt. 2024.",
      "\"V-Dem [Country-Year/Country-Date] Dataset v14\" Varieties of Democracy (V-Dem) Project.",
      "https://doi.org/10.23696/mcwt-fr58."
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

# The Structure of Aggregation (groups) and the codebook (sections), checked against
# their recorded sha256
get_pdf <- function(doc, name) {
  p <- file.path(src_dir, paste0(name, "_", version, ".pdf"))
  if (!file.exists(p)) {
    msg("Downloading", doc$url)
    download.file(doc$url, p, mode = "wb", quiet = TRUE)
  }
  if (sha256(p) != doc$sha256) {
    stop(basename(p), " doesn't match its recorded sha256: V-Dem may have changed it")
  }
  p
}
soa_path <- get_pdf(rel$soa, "structureofaggregation")
codebook_pdf <- get_pdf(rel$codebook, "codebook")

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
info[cb, on = .(cb_tag = tag), `:=`(name = trimws(gsub("\\s+", " ", i.name)), vartype = i.vartype, scale = i.scale,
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
    num <- nrow(x) && is.numeric(x$value)
    ind_rows[[m$tag]] <<- data.table(
      tag = m$tag, value_type = value_type(dt[[m$tag]]), n_obs = nrow(x),
      vmin = if (num) min(x$value) else NA_real_, vmax = if (num) max(x$value) else NA_real_,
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

# Descriptions written for vdemlite (data-raw/descriptions, GitHub #12), by codebook
# entry: versions (_osp, _ord, _mean) and options share their variable's or question's
desc_csv <- "data-raw/descriptions/descriptions.csv"
# read.csv, not fread: this data.table version leaves the CSV's escaped quotes ("")
# doubled in the text it reads
read_csv <- function(f) as.data.table(read.csv(f, encoding = "UTF-8", colClasses = "character",
                                                 na.strings = character()))
desc <- if (file.exists(desc_csv)) read_csv(desc_csv) else
  data.table(tag = character(), description = character())
info[desc, on = .(cb_tag = tag), description := i.description]
undescribed <- info[is.na(description), unique(cb_tag)]
if (length(undescribed)) {
  msg("Note:", length(undescribed), "codebook entries without a description (draft.R):",
      paste(head(undescribed, 10), collapse = ", "), if (length(undescribed) > 10) "...")
}

# Sections, by codebook entry, from the codebook's table of contents (sections.R), named
# as in sections.csv (GitHub #17)
source(file.path(root, "sections.R"))
section_names <- read_csv(file.path(root, "sections.csv"))
cb_tags <- unique(info$cb_tag)
info[data.table(cb_tag = cb_tags,
                section = codebook_sections(cb_tags, read_codebook_toc(codebook_pdf), section_names)),
     on = "cb_tag", section := i.section]
msg("Sections:", paste0(info[, .N, by = section][order(-N), paste0(section, " (", N, ")")],
                        collapse = ", "))

# Lowest and highest possible values (ranges.R; GitHub #21), from the scale and answer
# categories, with the exceptions in ranges.csv; checked against the data
source(file.path(root, "ranges.R"))
range_overrides <- read_csv(file.path(root, "ranges.csv"))
info[cb, on = .(cb_tag = tag), responses := i.responses]
info[, has_osp := paste0(tag, "_osp") %in% tag]
info[, c("scale_min", "scale_max") := indicator_ranges(info, range_overrides)]
check_ranges(info)
msg("Ranges:", info[!is.na(scale_min), .N], "of", nrow(info), "indicators;",
    paste0(info[!is.na(scale_min), .N, by = .(r = paste0(scale_min, "-", scale_max))][order(-N),
           paste0(r, " (", N, ")")], collapse = ", "))
unused_overrides <- setdiff(range_overrides$tag, info$tag)
if (length(unused_overrides)) msg("Note: ranges.csv tags not in", version, ":", paste(unused_overrides, collapse = ", "))

codebook <- info[, .(
  tag, file, path, kind, question, option_label, cb_tag, name, description, section, vartype, scale,
  scale_min, scale_max, aggregation, value_type,
  has_hilo = !is.na(col_codelow) & !is.na(col_codehigh),
  has_sd = !is.na(col_sd), has_nr = !is.na(col_nr),
  first_year, last_year, n_countries, n_obs
)]
setorder(codebook, path, tag)
nanoparquet::write_parquet(codebook, file.path(out, "codebook.parquet"))

# 5. Groups (from the version's Structure of Aggregation; see structure.R) -----------

source(file.path(root, "structure.R"))
# Tags the documents list that aren't in V-Dem's dataset: steps in computing the Regimes
# of the World index (v14, v15). Any other tag missing from the version is an error.
known_missing <- c("v2elfrfair_osp_leg", "v2elfrfair_osp_ex", "v2elmulpar_osp_leg",
                   "v2elmulpar_osp_ex")
st <- read_structure(soa_path, known = c(codebook$tag, na.omit(codebook$question), known_missing))
unread <- st$raw[is.na(st$tag) & !grepl("^v2pa|^v2xpa", st$raw) & st$section != "1.3"]
if (length(unread)) {
  stop("Tags in the Structure of Aggregation that match nothing in ", version, ": ",
       paste(unique(unread), collapse = ", "), ". Add them to tag_fixes in structure.R.")
}
groups <- as.data.table(structure_groups(st))

# Topics: "indoctrination" comes from the Structure of Aggregation (above); the others
# are hand-picked sets from the package's 2024 lookup table (data-raw/lookup_tbl.rda),
# minus the third-party background variables (left out of the mirror) and any tag the
# version doesn't have
load("data-raw/lookup_tbl.rda")
topics <- as.data.table(lookup_tbl)[!is.na(addl_category) & addl_category != "background",
                                    .(group = gsub(" ", "_", addl_category), group_type = "topic", tag)]
topics[tag %in% names(tag_fixes), tag := tag_fixes[tag]]
topics <- topics[tag %in% c(codebook$tag, codebook$question)]
groups <- unique(rbind(groups, topics))

# A question name stands for all its options
groups[tag %in% codebook$question, tag_type := "question"]
groups[tag %in% codebook$tag, tag_type := "indicator"]
missing_tags <- sort(unique(groups[is.na(tag_type), tag]))
unexpected <- setdiff(missing_tags, known_missing)
if (length(unexpected)) {
  stop("Group tags not in ", version, ": ", paste(unexpected, collapse = ", "),
       ". Fix them in tag_fixes (structure.R), or add them to known_missing if V-Dem dropped them.")
}
if (length(missing_tags)) msg(length(missing_tags), "group tags not in", version, "(RoW steps) left out")
groups <- groups[!is.na(tag_type)]
setorder(groups, group_type, group, tag)
nanoparquet::write_parquet(groups, file.path(out, "groups.parquet"))
msg(uniqueN(groups$group), "groups")

# 6. Countries ---------------------------------------------------------------------

constant <- c("country_text_id", "country_name", "historical", "codingstart", "codingend",
              "codingstart_contemp", "codingend_contemp", "codingstart_hist",
              "codingend_hist", "gapstart1", "gapstart2", "gapstart3", "gapend1",
              "gapend2", "gapend3")
check <- dt[, lapply(.SD, uniqueN), by = country_id, .SDcols = constant]
varying <- constant[vapply(constant, function(v) any(check[[v]] > 1), logical(1))]
if (length(varying)) stop("Expected constant within country, but vary: ", paste(varying, collapse = ", "))
# Regions: each country's region in most years. In v14, e_regionpol is missing or
# different in 2022 for a few countries (Mongolia, Cyprus, Kosovo, ...)
usual <- function(x) {
  x <- x[!is.na(x)]
  if (length(x)) as.integer(names(which.max(table(x)))) else NA_integer_
}
regions <- dt[, lapply(.SD, usual), by = country_id, .SDcols = region_cols]
odd <- merge(dt[, c("country_id", "country_name", "year", region_cols), with = FALSE], regions,
             by = "country_id", suffixes = c("", ".usual"))
odd <- odd[Reduce(`|`, lapply(region_cols, function(v) {
  !mapply(identical, as.integer(odd[[v]]), odd[[paste0(v, ".usual")]])
}))]
if (nrow(odd)) {
  msg("Region codes differing from a country's usual one, ignored:",
      paste(unique(paste0(odd$country_name, " (", odd$year, ")")), collapse = ", "))
}
countries <- dt[, c(lapply(.SD, `[`, 1), list(first_year = min(year), last_year = max(year))),
                by = country_id, .SDcols = constant]
countries <- merge(countries, regions, by = "country_id")
setcolorder(countries, c("country_id", constant, region_cols, "first_year", "last_year"))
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
    groups = paste0("V-Dem Structure of Aggregation ", version, " (", rel$soa$url,
                    "), read by data-raw/mirror/structure.R; other topics from vdemlite's lookup_tbl"),
    sections = paste0("V-Dem Codebook ", version, " (", rel$codebook$url, "), table of contents read ",
                      "by data-raw/mirror/sections.R, named as in data-raw/mirror/sections.csv"),
    ranges = paste("Scale and answer categories from the codebook, by data-raw/mirror/ranges.R,",
                   "with the exceptions in data-raw/mirror/ranges.csv; checked against the data")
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
# The manifest's checksum tells the package when a version's files have been rebuilt (a
# fix), so it replaces its cached copies
versions[[version]] <- list(version = version, path = paste0(version, "/"),
                            built = format(Sys.Date()),
                            manifest_md5 = unname(tools::md5sum(file.path(out, "manifest.json"))))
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
