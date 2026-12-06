## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new release.
* Possibly misspelled words: "checksums" is spelled correctly (the files are checked
  against published checksums).
* Title case: `tools::toTitleCase()` suggests "(v-Dem)". "V-Dem" is the name the
  Varieties of Democracy project goes by, with a capital V, so the title keeps it.

## Test environments

* Local: macOS, R 4.6.1
* GitHub Actions: macOS (R release), Windows (R release), Ubuntu (R devel, release, oldrel-1 and 4.3, the minimum)
* win-builder: R devel (1 note, the one above)

## Internet resources

The package downloads V-Dem data on request from a public mirror on Hugging Face
(<https://huggingface.co/datasets/eteitelbaum/vdem-parquet>).

* Examples that download data run only interactively and on the package website
  (`@examplesIf interactive() || ...`); `cleardem()`'s examples are in `\dontrun{}`
  because they delete the user's downloaded files.
* Tests never use the network: they run against a small sample of the mirror shipped
  in `inst/extdata/mirror-sample` (137 KB).
* When the mirror can't be reached, functions stop with an informative message;
  downloads give up on a connection that can't be made within 30 seconds or that
  stalls, rather than hang.

## Files written

Downloads are kept in `tools::R_user_dir("vdemlite", "cache")`, and only when the user
calls a function that fetches data. If that folder can't be written, the package uses
a folder in `tempdir()` and says so. Tests set the download folder to a temporary
directory, so nothing is written outside `tempdir()` during checks.

## Data license

The package code is MIT. The V-Dem data (including the test sample) are CC BY-SA 4.0,
noted in `inst/COPYRIGHTS` and the `Copyright` field.
