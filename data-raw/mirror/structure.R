# Read V-Dem's "Structure of V-Dem Indices, Components, and Indicators" (the Structure of
# Aggregation) into a table: one row per tag listed, with the index it's listed under.
# Used by build.R to make each version's groups. Needs poppler's `pdftotext`.
#
# The documents list each index with its components below it, indented. Sections:
#   1.1  the five high-level democracy indices, nested down to indicators
#   1.2  other indices built from V-Dem data (v14, v15: nested; v16: one level per block,
#        sub-indices in their own blocks)
#   1.3  party-system indices (v16; V-Party data, left out)
#   1.4  indoctrination indices (v16; one level per block)
# Underscores are lost in the PDF's text ("v2x polyarchy"), so tags are rejoined against
# `known`, V-Dem's tags for the version.

# Typos in the documents' tags, as joined from the text, and V-Dem's tag for each
tag_fixes <- c(
  v2exrmhsol_2_mean = "v2exrmhsol_2", v2exrmhsol_3_mean = "v2exrmhsol_3",  # v14-v15
  v2exrmhsho_4_mean = "v2exrmhsol_4", v2cacadfree = "v2caacadfree",
  v2csessorgs = "v2cseeorgs", v2xps_egaldem_stock = "v2x_egaldem_stock",   # v16
  v2x_participdem = "v2x_partipdem", v2edpoledrim = "v2edpoledprim"
)

read_structure <- function(pdf, known) {
  known <- c(known, names(tag_fixes))
  txt <- system2("pdftotext", c("-layout", shQuote(pdf), "-"), stdout = TRUE)
  section <- title <- NA_character_
  rows <- list()
  i <- 0L
  while (i < length(txt)) {
    i <- i + 1L
    l <- gsub("\f", "", txt[i], fixed = TRUE)
    h <- regmatches(l, regexec("^\\s*(1\\.[1-9])\\s+([A-Z].*?)\\s*$", l, perl = TRUE))[[1]]
    if (length(h)) { section <- h[2]; title <- h[3]; next }
    if (is.na(section)) next
    # The tag: the last run of word tokens starting with v2/v3/e_, before an optional
    # uniqueness score
    m <- regmatches(l, regexec(
      "^(\\s*)(.*?)\\s{2,}((?:v[23]|e_)[A-Za-z0-9_]*(?: [A-Za-z0-9_-]+)*)(?:\\s+[0-9.]+)?\\s*$",
      l, perl = TRUE))[[1]]
    if (!length(m)) next
    raw <- m[4]
    # A tag broken over two lines ("v2x electoral in-" / "tegrity")
    if (grepl("-$", raw) && i < length(txt)) {
      raw <- paste0(sub("-$", "", raw), trimws(txt[i + 1L]))
      i <- i + 1L
    }
    toks <- strsplit(raw, " ")[[1]]
    tag <- NA_character_
    for (k in seq_along(toks)) {
      cand <- paste(toks[seq_len(k)], collapse = "_")
      if (cand %in% known) tag <- cand
    }
    if (!is.na(tag) && tag %in% names(tag_fixes)) tag <- tag_fixes[[tag]]
    rows[[length(rows) + 1L]] <- data.frame(
      section = section, section_title = title, line = i, indent = nchar(m[2]), name = trimws(m[3]),
      raw = raw, tag = tag
    )
  }
  st <- do.call(rbind, rows)

  # Blocks start at the left margin; depth within a block from its distinct indents
  # (indents within a few characters of each other are one level: pages differ a little)
  st$block <- cumsum(st$indent <= 5)
  st$depth <- 0L
  for (b in unique(st$block)) {
    i <- which(st$block == b)
    ind <- st$indent[i]
    lv <- sort(unique(ind))
    lv <- lv[c(TRUE, diff(lv) > 6)]
    st$depth[i] <- findInterval(ind + 6, lv) - 1L
  }
  # Errors in v14 and v15 that the text alone doesn't catch: the forced labor and domestic
  # movement indices both have v2xcl_slave as their tag (the one whose components are
  # v2cldmove* is v2xcl_dmove), and "HOS removal by the military" has option 3's tag
  # (the military is option 4)
  for (b in unique(st$block)) {
    i <- which(st$block == b)
    if (identical(st$tag[i[1]], "v2xcl_slave") && all(grepl("^v2cldmove", st$tag[i[-1]]))) {
      st$tag[i[1]] <- "v2xcl_dmove"
    }
  }
  military <- grepl("^HOS removal by the military", st$name) & st$tag %in% "v2exrmhsol_3"
  st$tag[military] <- "v2exrmhsol_4"

  # Parent: the nearest row above in the block with a smaller depth
  st$parent <- NA_character_
  for (r in seq_len(nrow(st))) {
    up <- which(st$block[seq_len(r - 1)] == st$block[r] & st$depth[seq_len(r - 1)] < st$depth[r])
    if (length(up)) st$parent[r] <- st$tag[max(up)]
  }
  st
}

# Groups from a version's structure (read_structure()): a data frame of group,
# group_type (level, other_indices, topic or index) and tag.
#
# * Levels, V-Dem's terms for the democracy indices (section 1.1): "high_level" (the five
#   democracy indices), "mid_level" (their components, such as the liberal component
#   index), "lower_level" (the indices below those) and "indicator".
# * "other_indices": the indices outside the five (V-Dem's "Indices Created Using V-Dem
#   Data" and, from v16, the indoctrination indices).
# * "indoctrination", a topic: everything in V-Dem's section on indoctrination (v16 on).
# * "<index>_all" for every index listed with components: the index and everything that
#   goes into it, all the way down. v14 and v15 nest sub-indices inside their index; v16
#   lists each index's direct components and gives sub-indices their own blocks, so a
#   component that has its own block brings its components too. Two kinds of index are
#   the exception, and come without their components (each has its own group): the five
#   democracy indices (an index that includes v2x_polyarchy doesn't bring polyarchy's
#   components) and the electoral regime index, v2x_elecreg, which v16 lists in many
#   indices as a gate (whether elections are on course) and whose components are about
#   20 election-type and executive-selection variables. v2x_api and v2x_mpi, the two halves of
#   v2x_polyarchy listed one after the other, get no group of their own.
structure_groups <- function(st) {
  # Party-system indices (section 1.2 in v14 and v15, 1.3 in v16) are left out: their
  # components are V-Party data, not in this dataset
  party <- st$block %in% st$block[st$depth == 0 & grepl("^v2xpa", st$tag)]
  st <- st[!is.na(st$tag) & !party & st$section != "1.3", ]
  sec11 <- st$section == "1.1"
  high <- unique(st$tag[sec11 & st$depth == 0])
  if (length(high) != 5) stop("Expected 5 democracy indices in section 1.1, found ", length(high))
  no_group <- c("v2x_api", "v2x_mpi")
  not_expanded <- c(high, "v2x_elecreg")

  # Everything listed under each row, within its block
  below <- function(r) {
    b <- which(st$block == st$block[r] & seq_len(nrow(st)) > r)
    end <- b[st$depth[b] <= st$depth[r]]
    if (length(end)) b <- b[b < min(end)]
    st$tag[b]
  }
  direct <- list()
  for (r in seq_len(nrow(st))) {
    t <- st$tag[r]
    if (t %in% no_group) next
    kids <- below(r)
    if (length(kids)) direct[[t]] <- unique(c(direct[[t]], kids))
  }
  expand <- function(t, seen = character()) {
    out <- direct[[t]]
    for (k in intersect(out, setdiff(names(direct), c(not_expanded, seen, t)))) {
      out <- c(out, expand(k, c(seen, t)))
    }
    unique(out)
  }
  indices <- names(direct)
  all <- do.call(rbind, lapply(indices, function(t) {
    data.frame(group = paste0(t, "_all"), group_type = "index", tag = unique(c(t, expand(t))))
  }))

  # Levels, from section 1.1 only; a democracy index listed inside another (as
  # v2x_polyarchy is) stays high-level
  is_index <- st$tag %in% indices | grepl("^v2x", st$tag)
  s11 <- st[sec11, ]
  lvl <- ifelse(s11$tag %in% high, "high_level",
                ifelse(!is_index[sec11], "indicator",
                       ifelse(s11$depth == 1, "mid_level", "lower_level")))
  levels <- unique(data.frame(group = lvl, group_type = "level", tag = s11$tag))

  # Other indices: every index outside section 1.1's levels
  other <- setdiff(unique(st$tag[!sec11 & is_index]), levels$tag)

  # A topic for V-Dem's section on indoctrination (from v16): its indices and the
  # questions they're built from
  ed <- unique(st$tag[grepl("Indoctrination", st$section_title)])
  topic <- if (length(ed)) data.frame(group = "indoctrination", group_type = "topic", tag = ed)

  rbind(levels,
        data.frame(group = "other_indices", group_type = "other_indices", tag = other),
        topic,
        all)
}
