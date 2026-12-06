# Changelog

## vdemlite 0.1.0

vdemlite no longer bundles a slice of the V-Dem data. It downloads only
the indicators you ask for, from a Parquet mirror of the full V-Dem
Country-Year dataset (v14, v15 and v16), and caches them so each is
downloaded once.

### Breaking changes

- The bundled `vdemlite` dataset is gone. Use
  [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md).
- [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
  returns all years by default (1789 to the latest year), not 1970–2023.
- [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
  stops with an error for unknown indicator tags and country codes (it
  used to drop them silently), suggesting close matches. The
  `"background"` group is gone: the mirror leaves out third-party
  variables.
- [`searchdem()`](https://eteitelbaum.github.io/vdemlite/reference/searchdem.md)
  and
  [`summarizedem()`](https://eteitelbaum.github.io/vdemlite/reference/summarizedem.md)
  return data frames, not gt tables. For an interactive table use
  [`View()`](https://rdrr.io/r/utils/View.html), `gt::gt()` or
  [`DT::datatable()`](https://rdrr.io/pkg/DT/man/datatable.html).
- Groups follow V-Dem’s *Structure of Aggregation*, using its terms.
  `"high_level"` is now the five democracy indices and replaces
  `"big_5"`; it used to include V-Dem’s other indices too, which are now
  `"other_indices"`. `"mid_level"`, `"lower_level"` and `"indicator"`
  are what goes into the five. Each index’s `_all` group now holds
  everything that goes into it, all the way down
  ([\#11](https://github.com/eteitelbaum/vdemlite/issues/11)).
- `searchdem("v2x_civlib")` finds the civil liberties index; for the
  index and its components use `searchdem("v2x_civlib_all")`.

### New features

- All 1,909 V-Dem indicators (except third-party “Others” variables),
  including every version of expert-coded variables (`_osp`, `_ord`,
  `_mean`) and multiple-selection questions.
- [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
  gains `latest` (each country’s most recent values), `hilo` and `sd`
  (uncertainty), `min_coders` (number of coders) and `version` (V-Dem
  v14, v15 or v16).
- [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
  renames indicators you name:
  `fetchdem(c(polyarchy = "v2x_polyarchy"))`
  ([\#3](https://github.com/eteitelbaum/vdemlite/issues/3)).
- [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
  and
  [`summarizedem()`](https://eteitelbaum.github.io/vdemlite/reference/summarizedem.md)
  take country names (`"Sweden"`) and V-Dem’s six regions
  (`"Sub-Saharan Africa"`) as well as codes in `countries`, and
  `fetchdem(region = TRUE)` adds each country’s region
  ([\#10](https://github.com/eteitelbaum/vdemlite/issues/10)).
- [`country_search()`](https://eteitelbaum.github.io/vdemlite/reference/country_search.md)
  lists V-Dem’s countries with their codes, regions and years, or finds
  them by name.
- An `_all` group for every index V-Dem lists with its components, such
  as the mid-level component indices (`v2x_liberal_all`,
  `v2x_partip_all`, `v2xdl_delib_all`, `v2x_egal_all`); and an
  `"indoctrination"` topic with V-Dem’s indoctrination indices and their
  questions (v16); all groups are listed in
  [`?indicator_groups`](https://eteitelbaum.github.io/vdemlite/reference/indicator_groups.md).
- [`searchdem()`](https://eteitelbaum.github.io/vdemlite/reference/searchdem.md)
  searches the names, tags and descriptions of all indicators, and shows
  each index’s group. The descriptions, one sentence per variable saying
  what it measures and which way is higher, were written for vdemlite,
  drafted with Claude and checked against the V-Dem Codebook
  ([\#12](https://github.com/eteitelbaum/vdemlite/issues/12)).
- [`cleardem()`](https://eteitelbaum.github.io/vdemlite/reference/cleardem.md)
  deletes downloaded files.
- `citation("vdemlite")` gives V-Dem’s suggested citations for the
  dataset and measurement model, and one for the package.

### Other changes

- Far fewer dependencies: curl, jsonlite and nanoparquet (previously
  dplyr, tidyr, stringr, gt, gtExtras and rlang).
- The package code is now under the MIT license (it was CC BY-SA 4.0).
  The V-Dem data keep V-Dem’s CC BY-SA 4.0 license; see
  `inst/COPYRIGHTS` for the sample used in the tests.
