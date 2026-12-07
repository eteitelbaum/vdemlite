# V-Dem Parquet mirror: build scripts

These scripts turn a V-Dem release into the Parquet files that `vdemlite` downloads from the mirror. They are not part of the installed package (`data-raw/` is in `.Rbuildignore`).

## Build a version

From the package root:

```sh
Rscript data-raw/mirror/build.R v16     # download (if needed), build: about 20 seconds
Rscript data-raw/mirror/validate.R v16  # compare every value with the source CSV: about 10 seconds
Rscript data-raw/mirror/check-versions.R build v16  # run each package function on the build
```

After uploading, `Rscript data-raw/mirror/check-versions.R` runs each function against every version on Hugging Face. The package tests use only a small v16 sample, so this is the check that the other versions work.

Needs `data.table`, `nanoparquet`, `jsonlite`, `cli`, and `vdemdata` at the same major version as the release (its codebook supplies names and variable types). For an older release, install its vdemdata into a separate library and put that first, for example:

```sh
Rscript -e 'remotes::install_github("vdeminstitute/vdemdata@V15", lib = "~/vdemdata-v15")'
R_LIBS=~/vdemdata-v15 Rscript data-raw/mirror/build.R v15
```

Rebuilding a published release rewrites its `manifest.json` (build date and code version) even when no file changed. Upload only the files that changed, or the package downloads the new manifest for nothing. The source zip is downloaded to `data-raw/mirror/source/` and the output is written to `data-raw/mirror/build/`; neither is tracked by git.

To add a release, add an entry to `releases` at the top of `build.R` (download URL, CSV name, DOI, citation). Then update the package's V-Dem citations in `inst/CITATION`, the README and the Get started article from the release's `suggested_citation.pdf` (authors change between releases), and the list of versions available where the docs give it: `version` in `R/fetchdem.R`, `R/searchdem.R` and `cleardem()` in `R/mirror.R`, the README and the Get started article. Draft descriptions for any new codebook entries (`data-raw/descriptions/draft.R`), check them (`check.R`, then `verify.R`, which has a second model compare each with its codebook entry; `draft.R revise` redrafts what it flags), and rebuild. After building, regenerate the Groups page with `groups-doc.R` and the test sample with `sample.R`.

The Hugging Face dataset card is `dataset-card.md`; the build fills in the repo name (`eteitelbaum/vdem-parquet`, or the `VDEM_MIRROR_REPO` environment variable if set) and the latest version, and writes it to `build/README.md`. Its settings block (`configs`) makes the Hugging Face data viewer show the codebook, countries, groups and an example indicator instead of trying to combine every file.

## What a version contains

```
build/
  README.md                     dataset card for Hugging Face
  versions.json                 versions built, and the latest
  v16/
    manifest.json               source, license, citation, build details, every file with checksums
    codebook.parquet            one row per indicator: file, kind, name, description, section, type, scale range, bounds/SD/coders, years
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

**Groups** come from each version's *Structure of Aggregation* (V-Dem's "Structure of V-Dem Indices, Components, and Indicators"), which the build downloads (address and sha256 in `releases`) and `structure.R` reads with poppler's `pdftotext`:

- Levels are V-Dem's terms for the five democracy indices (document section 1.1): `high_level` (the five), `mid_level`, `lower_level`, `indicator`. V-Dem's other indices (section 1.2, and from v16 the indoctrination indices in 1.4) are `other_indices`; the party-system indices (V-Party data) are left out.
- `<index>_all` for every index listed with components: the index and everything that goes into it, down to the indicators. v14 and v15 nest sub-indices inside their index; v16 gives each sub-index its own block, so `structure.R` follows them. The five democracy indices and the electoral regime index (`v2x_elecreg`) come without their components when another index includes them; each has its own group.
- Topics (`civic_space` and others) come from the package's 2024 `lookup_tbl`, keeping the tags the version has, except `indoctrination` (v16 on): everything in the document's section on indoctrination.

The PDF's text loses underscores (`v2x polyarchy`), so tags are rejoined against the release's tags; typos in the documents are corrected in `tag_fixes` in `structure.R`, and two v14/v15 errors (swapped forced-labor and domestic-movement tags; the military option of HOS removal) by rule. A tag the build can't match, or a group tag missing from the version, stops the build unless it is a known exception (`known_missing`: steps in computing the Regimes of the World index).

**Sections** (`section` in `codebook.parquet`) come from the table of contents of each version's codebook, which the build downloads (address and sha256 in `releases`) and `sections.R` reads with `pdftotext`. Each codebook entry gets the heading it's listed under, named as in `sections.csv`: Part III's sections by name ("Civil Liberty" becomes "Civil liberties"); the democracy indices, other indices, party-system indices, indoctrination indices and ordinal versions of indices are all "Indices"; historical V-Dem (`v3...`) is "Historical V-Dem"; the Digital Society Survey is "Digital society" and the rest of Varieties of Indoctrination "Indoctrination". Versions and options share their entry's section. A section therefore follows the version's codebook: in v14 the regime variables (`v2reg...`) are in "The executive" and the legitimation variables (`v2exl_legit...`) in "Legitimation"; from v15 they are in "Regime" and "Exclusion". The build stops on an entry the table of contents doesn't list, or a heading `sections.csv` doesn't name (add a row for it).

**Scale ranges** (`scale_min`, `scale_max` in `codebook.parquet`) are the lowest and highest values the scale allows, not the data: since 1990 some indicators never reach their top category. `ranges.R` sets them from the codebook:
- versions on the answer scale (`_osp`, `_ord`, `_mean`, `_mode`): 0 to the top answer category
- V-Dem's grouped indices and the options of multiple-selection questions: 0 to 1
- indices: the range in their scale ("from low to high (0-1)")
- yes/no variables: 0 to 1
- other ordinal variables: 0 to the top category

Model estimates, counts, percentages, years, nominal codes and text have none. `ranges.csv` lists the exceptions, each with its reason: places where the codebook's scale is wrong, or where it has codes that aren't points on the scale ("95: Constitution suspended"). The build stops if an `_osp` or `_ord` has no range, or if any value lies outside its range.

## License

The data files are a reshaped copy of the V-Dem dataset, released under CC BY-SA 4.0 like the original. Cite V-Dem (citation and DOI in `manifest.json`).
