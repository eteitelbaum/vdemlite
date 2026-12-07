---
license: cc-by-sa-4.0
pretty_name: V-Dem Country-Year Dataset (unofficial Parquet mirror)
language:
- en
tags:
- political-science
- democracy
- v-dem
- varieties-of-democracy
- social-science
- country-year
- panel-data
size_categories:
- 10M<n<100M
configs:
- config_name: codebook
  data_files: "{{latest}}/codebook.parquet"
  default: true
- config_name: countries
  data_files: "{{latest}}/countries.parquet"
- config_name: groups
  data_files: "{{latest}}/groups.parquet"
- config_name: country_years
  data_files: "{{latest}}/country_years.parquet"
- config_name: example_v2x_polyarchy
  data_files: "{{latest}}/indicators/v2x/v2x_polyarchy.parquet"
---

# V-Dem Country-Year Dataset: unofficial Parquet mirror

> **Unofficial.** This is an independent copy of the [V-Dem dataset](https://www.v-dem.net/data/the-v-dem-dataset/), reorganized for downloading one indicator at a time. It is not produced or endorsed by the V-Dem Institute. For the official data and documentation, go to [v-dem.net](https://www.v-dem.net/data/the-v-dem-dataset/).

The Varieties of Democracy (V-Dem) Country-Year dataset has more than 4,600 columns. This mirror stores **each measure as its own small Parquet file** (median about 10 KB), with its uncertainty bounds, standard deviation and number of coders alongside, so you can download only what you need instead of the whole dataset.

- **Values are unchanged.** Every value, bound and SD is checked against V-Dem's CSV when the mirror is built.
- **One folder per V-Dem release** (`v14/`, `v15/`, `v16/`), so analyses can be reproduced. A published release changes only to correct an error in the mirror or to add a codebook column (its manifest's checksum in `versions.json` then changes); the data values never do. See "Changes to published releases" below.
- Built for the R package [vdemlite](https://github.com/eteitelbaum/vdemlite), but readable from any language that reads Parquet.

Current release: **{{latest}}** (V-Dem v16, March 2026): 1,909 indicators in 1,575 files, 202 countries, 1789–2025. Earlier releases: v15 (March 2025, 1,903 indicators, 1789–2024) and v14 (March 2024, 1,903 indicators, 1789–2023).

## Quick start

Each indicator file is at `{{latest}}/indicators/<folder>/<file>.parquet`; `codebook.parquet` gives every indicator's path.

**R**

```r
url <- "https://huggingface.co/datasets/{{repo}}/resolve/main/{{latest}}/indicators/v2x/v2x_polyarchy.parquet"
f <- tempfile(fileext = ".parquet")
download.file(url, f, mode = "wb")
polyarchy <- nanoparquet::read_parquet(f)   # or arrow::read_parquet(f)
```

**Python**

```python
import pandas as pd   # needs huggingface_hub installed for hf:// paths
polyarchy = pd.read_parquet("hf://datasets/{{repo}}/{{latest}}/indicators/v2x/v2x_polyarchy.parquet")
```

**DuckDB** (reads directly over HTTP, and can join files)

```sql
SELECT c.country_name, p.year, p.value, p.codelow, p.codehigh
FROM 'hf://datasets/{{repo}}/{{latest}}/indicators/v2x/v2x_polyarchy.parquet' p
JOIN 'hf://datasets/{{repo}}/{{latest}}/countries.parquet' c USING (country_id)
WHERE p.year >= 2000;
```

To pin a release, use the git tag of the same name: `resolve/{{latest}}/...` in URLs, or `hf://datasets/{{repo}}@{{latest}}/...`.

## Files

```
versions.json                    releases available, and the latest
{{latest}}/
  manifest.json                  source, license, citation, build details; every file with size and checksums
  codebook.parquet               one row per indicator
  groups.parquet                 named groups of indicators (from V-Dem's structure of indices)
  countries.parquet              one row per country
  country_years.parquet          identifiers that change over time
  indicators/<folder>/<file>.parquet
```

### Indicator files

Long format, one row per country-year with a value:

| Column | Meaning |
|---|---|
| `country_id`, `year` | Keys (join `countries.parquet` on `country_id` for names and codes) |
| `indicator` | The V-Dem variable tag |
| `value` | The value |
| `codelow`, `codehigh` | Where V-Dem provides them: the interval containing 68% of the measurement model's posterior, roughly ±1 SD (70% for `_ord` versions). **Not 95% confidence intervals.** |
| `sd` | Where V-Dem provides it: posterior standard deviation, for conventional confidence intervals |
| `nr` | For expert-coded variables: number of coders. V-Dem advises against using estimates from 3 or fewer coders and recommends 5 or more |

Columns that don't apply to a measure are absent from its file.

**One file per measure.** Expert-coded variables come in several versions, each its own file: the measurement model estimate (`v2elfrfair`), the estimate on the original scale (`_osp`), the most likely ordinal category (`_ord`), and the plain average of coders' answers (`_mean`). The `_osp`, `_ord` and `_mean` files carry the main variable's number of coders.

**Multiple-selection questions** ("choose all that apply") are one file per question, with each answer option as its own `indicator`: `v2elsnlfc.parquet` holds `v2elsnlfc_0` (Rural) to `v2elsnlfc_21` (None of the above).

**Folders** group files by tag prefix: `v2x` (main indices), `v2el` (elections), `v2ex` (executive), `v3...` (historical V-Dem), `e` (V-Dem's ordinal versions of indices), and so on.

### Tables

- **`codebook.parquet`**: for each indicator, its file and path; its kind (`main`, `osp`, `ord`, `mean`, `mode`, `option`, `categorized`); the question and option label for multiple-selection options; short name, variable type (A, C, D, ...), scale and aggregation method from the V-Dem codebook; a one-sentence `description`; the `section` of the codebook it's listed in ("The media", "Elections", ...; all indices are in "Indices"), from that release's codebook table of contents; `scale_min` and `scale_max`, the lowest and highest values its scale allows, from the codebook's scale and answer categories rather than the data (none for model estimates, counts, percentages, years, nominal codes and text); whether it has bounds, SD and coder counts; years and countries covered. The descriptions were written for vdemlite, summarizing the V-Dem Codebook in our own words (drafted with an AI model, Claude, and checked by a second model and by hand; [how they were made](https://github.com/eteitelbaum/vdemlite/blob/main/data-raw/descriptions/README.md)); see the [official V-Dem codebook](https://www.v-dem.net/data/the-v-dem-dataset/) for the exact question wording and response scales.
- **`groups.parquet`**: named groups of indicators following V-Dem's structure of indices (e.g., `v2x_libdem_all` is the liberal democracy index and its components; `v2x_liberal_all` is the liberal component index and its components; `high_level` is the five high-level democracy indices; `other_indices` is V-Dem's other indices). Each version's groups are read from that version's *Structure of Aggregation* document, with tags matched to the release's names; an `_all` group holds an index and everything that goes into it, down to the indicators.
- **`countries.parquet`**: country ID, text ID and name; coding periods and gaps; V-Dem's region codes (`e_regionpol`, `e_regiongeo`, `e_regionpol_6C`, `e_regionpol_7C`). In this dataset `gapstart`/`gapend` are the first and last years *without* data in a gap.
- **`country_years.parquet`**: identifiers that change over time: COW code, historical name, project, gap index, historical date.

## What's left out

**Third-party variables** from V-Dem's "Others" section (codebook type E: Freedom House, Polity, World Bank governance indicators, Transparency International, Maddison and Clio Infra, Correlates of War, and others) are not included, because V-Dem's license may not cover data that comes from other sources. Get them from the V-Dem download or from their original sources. V-Dem's own ordinal versions of indices (`e_v2x_*_3C`, `_4C`, `_5C`) are included, and V-Dem's region codes are in `countries.parquet`.

Everything else in the Country-Year V-Dem Full+Others dataset is here.

## Citation

Please cite V-Dem for the data, as V-Dem asks:

> Coppedge, Michael, John Gerring, Carl Henrik Knutsen, Staffan I. Lindberg, Jan Teorell, David Altman, Fabio Angiolillo, Michael Bernhard, Agnes Cornell, M. Steven Fish, Linnea Fox, Lisa Gastaldi, Haakon Gjerløw, Adam Glynn, Ana Good God, Allen Hicken, Katrin Kinzelbach, Joshua Krusell, Kyle L. Marquardt, Kelly McMann, Valeriya Mechkova, Juraj Medzihorsky, Anja Neundorf, Pamela Paxton, Daniel Pemstein, Josefine Pernes, Johannes von Römer, Brigitte Seim, Rachel Sigman, Svend-Erik Skaaning, Jeffrey Staton, Aksel Sundström, Marcus Tannenberg, Eitan Tzelgov, Yi-ting Wang, Tore Wig, Steven Wilson and Daniel Ziblatt. 2026. "V-Dem [Country-Year/Country-Date] Dataset v16." Varieties of Democracy (V-Dem) Project. https://doi.org/10.23696/vdemds26.

> Pemstein, Daniel, Kyle L. Marquardt, Eitan Tzelgov, Yi-ting Wang, Juraj Medzihorsky, Joshua Krusell, Farhad Miri, and Johannes von Römer. 2026. "The V-Dem Measurement Model: Latent Variable Analysis for Cross-National and Cross-Temporal Expert-Coded Data." V-Dem Working Paper No. 21, 11th edition. University of Gothenburg: Varieties of Democracy Institute.

V-Dem's full list of suggested citations is in its [dataset download](https://www.v-dem.net/data/the-v-dem-dataset/).

## License and changes

The V-Dem dataset is published under the [Creative Commons Attribution-ShareAlike 4.0 license](https://creativecommons.org/licenses/by-sa/4.0/). This mirror is a derivative and is released under the same license.

Changes from the original: the data are reshaped from one wide table into one long file per measure (one per multiple-selection question); rows without a value are dropped; country identifiers are moved to separate tables; third-party "Others" variables are left out. No values are altered.

## Changes to published releases

Each change adds to the codebook; the indicator files and their values stay the same.

- **December 5, 2026:** `description` added to `codebook.parquet` (v14–v16).
- **December 7, 2026:** `section`, `scale_min` and `scale_max` added to `codebook.parquet` (v14–v16).

## How it's built

The build and validation scripts are in the vdemlite repository under [`data-raw/mirror/`](https://github.com/eteitelbaum/vdemlite/tree/main/data-raw/mirror). Each release's `manifest.json` records the source file's SHA-256 checksum, the build date and code version, and a size, MD5 and SHA-256 for every file.

Questions or problems: open an issue at [github.com/eteitelbaum/vdemlite](https://github.com/eteitelbaum/vdemlite/issues).
