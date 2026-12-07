# The lowest and highest possible value of each indicator (GitHub #21), for codebook.parquet's
# `scale_min` and `scale_max`. Used by build.R. A range is the scale's, not the data's: since
# 1990 some indicators never reach their top category, so the data would understate it.
#
# Rules, by kind of measure (see build.R for the kinds):
#   osp, ord, mean, mode  0 to the top answer category, from the codebook's responses
#                         ("0: ... 1: ... 4: ..."); for an index's _osp, the range in its
#                         scale ("scaled low to high (0-1)")
#   categorized           0 to 1 (V-Dem's grouped indices: 0, 0.5, 1 for three groups)
#   option                0 to 1 (the share of coders choosing it)
#   main                  - a model estimate (the variable has an _osp version): none
#                         - "Interval, from low to high (0-1)" or "(0-2)": that range
#                         - dichotomous or yes/no: 0 to 1
#                         - ordinal: 0 to the top answer category
#                         - anything else (counts, percentages, years, nominal codes,
#                           text): none
# ranges.csv overrides these, by tag, where the codebook is wrong or has codes outside the
# scale ("95: Constitution suspended"); each row says why.
#
# check_ranges() stops if an _osp or _ord has no range, or a value lies outside its range.

# The top of an ordered answer scale: codes "0:", "1:", ... in the order the responses give
# them, as long as they run on by one from 0 ("less than 50%: ..." and "95: ..." don't count).
# "3. " counts as "3:": the codebook has that typo (v2lgqugen), and a typo that cut a scale
# short would go unnoticed where the data never reach the top category. Older codebooks
# (v14, v15) give some codes with their old numbering in brackets: "0 (1): ...".
top_category <- function(responses) {
  if (is.na(responses)) return(NA_real_)
  codes <- as.integer(regmatches(responses, gregexpr("(?<![0-9.%(])[0-9]+(?=(?: \\([0-9]+\\))?:|\\. )", responses,
                                                     perl = TRUE))[[1]])
  top <- -1L
  for (k in codes) if (k == top + 1L) top <- k
  if (top < 1L) NA_real_ else as.numeric(top)
}

# "(0-1)" or "(0-2)" in a scale's text
scale_bounds <- function(scale) {
  m <- regmatches(scale, regexec("\\(([0-9]+)-([0-9]+)\\)", scale))[[1]]
  if (length(m)) as.numeric(m[2:3]) else c(NA_real_, NA_real_)
}

# tag, kind, vartype, scale, responses (the codebook entry's), has_osp (the variable has an
# _osp version): one row per indicator. Returns scale_min and scale_max, in that order.
indicator_ranges <- function(x, overrides) {
  lo <- hi <- rep(NA_real_, nrow(x))
  for (i in seq_len(nrow(x))) {
    k <- x$kind[i]; sc <- x$scale[i]; if (is.na(sc)) sc <- ""
    top <- top_category(x$responses[i])
    r <- if (k %in% c("osp", "ord", "mean", "mode")) {
      if (k == "osp" && x$vartype[i] == "D") scale_bounds(sc) else c(if (is.na(top)) NA else 0, top)
    } else if (k %in% c("categorized", "option")) {
      c(0, 1)
    } else if (x$has_osp[i]) {
      c(NA, NA)
    } else if (grepl("^Interval, from low to high \\([0-9]+-[0-9]+\\)", sc)) {
      scale_bounds(sc)
    } else if (grepl("^(Dichotomous|Binary|yes/no)", sc)) {
      c(0, 1)
    } else if (grepl("^Ordinal", sc) && !is.na(top)) {
      c(0, top)
    } else {
      c(NA, NA)
    }
    lo[i] <- r[1]; hi[i] <- r[2]
  }
  o <- match(x$tag, overrides$tag)
  has <- !is.na(o)
  lo[has] <- suppressWarnings(as.numeric(overrides$scale_min[o[has]]))
  hi[has] <- suppressWarnings(as.numeric(overrides$scale_max[o[has]]))
  data.frame(scale_min = lo, scale_max = hi)
}

# x: tag, kind, scale_min, scale_max, and the lowest and highest value in the data (vmin,
# vmax). Stops on an _osp or _ord without a range, a value outside its range, or a range
# set at one end only.
check_ranges <- function(x) {
  problems <- character()
  none <- x$tag[x$kind %in% c("osp", "ord") & (is.na(x$scale_min) | is.na(x$scale_max))]
  if (length(none)) problems <- c(problems, paste("_osp/_ord without a range:", paste(none, collapse = ", ")))
  half <- x$tag[is.na(x$scale_min) != is.na(x$scale_max)]
  if (length(half)) problems <- c(problems, paste("Range set at one end only:", paste(half, collapse = ", ")))
  out <- !is.na(x$scale_min) & !is.na(x$vmin) &
    (x$vmin < x$scale_min - 1e-9 | x$vmax > x$scale_max + 1e-9)
  if (any(out)) {
    problems <- c(problems, paste0("Values outside the range (set it in ranges.csv): ",
                                   paste0(x$tag[out], " [", x$scale_min[out], ", ", x$scale_max[out],
                                          "] has ", x$vmin[out], " to ", x$vmax[out], collapse = "; ")))
  }
  if (length(problems)) stop(paste(problems, collapse = "\n"))
  invisible(TRUE)
}
