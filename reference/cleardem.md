# Delete downloaded V-Dem files

[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
keeps the files it downloads from the V-Dem mirror on your computer, so
each indicator is downloaded only once. `cleardem()` deletes them: all
of them, or those of one V-Dem version. They are downloaded again when
next needed.

## Usage

``` r
cleardem(version = NULL)
```

## Arguments

- version:

  A V-Dem version (`"v14"`, `"v15"` or `"v16"`), or `NULL` (the default)
  for all versions.

## Value

The folder that was cleared, invisibly.

## Details

The files are kept in the folder given by
`tools::R_user_dir("vdemlite", "cache")`.

## Examples

``` r
if (FALSE) { # \dontrun{
cleardem()        # everything
cleardem("v16")   # one version
} # }
```
