# V-Dem Parquet mirror: build scripts

These scripts turn a V-Dem release into the Parquet files that `vdemlite` downloads from the mirror. They are not part of the installed package (`data-raw/` is in `.Rbuildignore`).

## Build a version

From the package root:

```sh
Rscript data-raw/mirror/build.R v16     # download (if needed), build: about 20 seconds
Rscript data-raw/mirror/validate.R v16  # compare every value with the source CSV: about 10 seconds
```

Needs `data.table`, `nanoparquet`, `jsonlite`, `cli`, and `vdemdata` at the same major version as the release (its codebook supplies names and variable types). The source zip is downloaded to `data-raw/mirror/source/` and the output is written to `data-raw/mirror/build/`; neither is tracked by git.

To add a release, add an entry to `releases` at the top of `build.R` (download URL, CSV name, DOI, citation). Then update the package's V-Dem citations in `inst/CITATION`, the README and the Get started article from the release's `suggested_citation.pdf` (authors change between releases).

The Hugging Face dataset card is `dataset-card.md`; the build fills in the repo name (`eteitelbaum/vdem-parquet`, or the `VDEM_MIRROR_REPO` environment variable if set) and the latest version, and writes it to `build/README.md`. Its settings block (`configs`) makes the Hugging Face data viewer show the codebook, countries, groups and an example indicator instead of trying to combine every file.

## What a version contains

```
build/
  README.md                     dataset card for Hugging Face
  versions.json                 versions built, and the latest
  v16/
    manifest.json               source, license, citation, build details, every file with checksums
    codebook.parquet            one row per indicator: file, kind, name, type, bounds/SD/coders, years
    groups.parquet              fetchdem() group names -> indicators
    countries.parquet           one row per country (IDs, names, coding periods, V-Dem regions)
    country_years.parquet       identifiers that change over time (COW code, historical names)
    indicators/<folder>/<file>.parquet
```

**Indicator files** are long, one row per country-year with a value:

| Column | |
|---|---|
| `country_id`, `year` | Keys |
| `indicator` | The V-Dem tag |
| `value` | The value |
| `codelow`, `codehigh` | 68% highest posterior density interval (where V-Dem has one) |
| `sd` | Posterior SD (where V-Dem has one) |
| `nr` | Number of coders (expert-coded variables; `_osp`, `_ord` and `_mean` files carry the main variable's count) |

Each measure has its own file (`v2elfrfair`, `v2elfrfair_osp`, `v2elfrfair_ord`, `v2elfrfair_mean`), except multiple-selection questions: all options of a question are in one file (`v2elsnlfc.parquet` holds `v2elsnlfc_0` to `v2elsnlfc_21`). Folders group files by tag prefix (`v2x`, `v2el`, `v2xel`, ...).

**Left out:** third-party "Others" variables (codebook type E: Freedom House, Polity, World Bank, Maddison, and so on), whose licenses V-Dem's CC BY-SA 4.0 may not cover. V-Dem's own categorized indices (`e_v2x_*_3C/4C/5C`) are kept, and V-Dem's region codes are in `countries.parquet`.

**Groups** come from the package's `lookup_tbl`, built from V-Dem's *Structure of Aggregation* v14, in the document's order. The build adds a group for each mid-level index (`v2x_liberal_all`, `v2x_partip_all`, `v2xdl_delib_all`, `v2x_egal_all`) from the components listed under it, and corrects tags that don't match V-Dem's names (`tag_fixes`). A group tag missing from the version stops the build unless it is a known exception (`known_missing`: steps in computing the Regimes of the World index; the third-party background variables).

## License

The data files are a reshaped copy of the V-Dem dataset, released under CC BY-SA 4.0 like the original. Cite V-Dem (citation and DOI in `manifest.json`).
