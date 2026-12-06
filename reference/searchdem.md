# Search V-Dem indicators

Finds V-Dem indicators by tag, name or description, or lists the
indicators in a group. Give the tags it finds to
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md).

## Usage

``` r
searchdem(pattern = NULL, versions = FALSE, version = "latest")
```

## Arguments

- pattern:

  Text to search for, a group name, or `NULL` (the default) for all
  indicators.

- versions:

  If `TRUE`, list every version of a variable (`_osp`, `_ord`, `_mean`,
  ...) and every option of a multiple-selection question as its own row.

- version:

  V-Dem version: `"latest"` (the default) or a specific version; three
  versions are currently available: `"v14"`, `"v15"` and `"v16"`
  (V-Dem's March 2024, 2025 and 2026 releases).

## Value

A data frame (printed as a tibble if the tibble package is loaded) with
`tag`, `name`, `description`, `versions` (or `version`, with
`versions = TRUE`), `group`, the first and last year with data, and the
number of countries with data.

## Details

`searchdem()` reads its argument the way
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
does:

- A group name, such as `"high_level"` or `"v2x_civlib_all"` (an index
  and its components), or a multiple-selection question such as
  `"v2elsnlfc"`: the indicators
  [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
  would fetch for it. Every group is listed in
  [indicator_groups](https://eteitelbaum.github.io/vdemlite/reference/indicator_groups.md).

- Anything else: a search of tags, names and descriptions, ignoring
  case. It can be a regular expression, such as `"corrupt|bribe"`.

- Nothing: every indicator.

By default each variable is one row, with its other versions (see
"Indicators and groups" in
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md))
listed in `versions`. A multiple-selection question is one row under the
question's name, which
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
also accepts. For an index, `group` names the group that fetches it with
all its components (`NA` for other indicators).

`description` says in a sentence what the variable measures and what
higher values mean. The descriptions were written for vdemlite (drafted
with an AI model and checked against the V-Dem Codebook); they summarize
the codebook rather than quote it, so see the codebook for the exact
question wording and response scale.

For an interactive table you can sort and filter, use
`View(searchdem())` in RStudio or Positron; in an HTML document,
`DT::datatable(searchdem())` (needs the DT package).

## Examples

``` r
# Everything about corruption
searchdem("corrupt")
#> # A tibble: 13 × 8
#>    tag           name  description versions group first_year last_year countries
#>    <chr>         <chr> <chr>       <chr>    <chr>      <int>     <int>     <int>
#>  1 v2exbribe     Exec… How often … osp, or… NA          1789      2025       200
#>  2 v2excrptps    Publ… How often … osp, or… NA          1789      2025       200
#>  3 v2jucorrdc    Judi… How often … osp, or… NA          1789      2025       200
#>  4 v2jupoatck    Gove… How freque… osp, or… NA          1900      2025       183
#>  5 v2lgcrrpt     Legi… How often … osp, or… NA          1789      2025       197
#>  6 v2mecorrpt    Medi… How often … osp, or… NA          1900      2025       183
#>  7 v2x_corr      Poli… Overall po… 3C, 4C,… v2x_…       1789      2025       200
#>  8 v2x_execorr   Exec… Index of c… 3C, 4C,… v2x_…       1789      2025       200
#>  9 v2x_neopat    Neop… Index of n… NA       v2x_…       1789      2025       200
#> 10 v2x_pubcorr   Publ… Index of h… 3C, 4C,… v2x_…       1789      2025       200
#> 11 v2x_rule      Rule… Index of f… NA       v2x_…       1789      2025       200
#> 12 v2xnp_regcorr Regi… Index of h… NA       v2xn…       1789      2025       200
#> 13 v3lgcrrpt     Legi… How often … osp, or… NA          1789      2010        79

# Search by concept: descriptions use plain words, not only V-Dem's own
searchdem("vote buying")
#> # A tibble: 3 × 8
#>   tag           name   description versions group first_year last_year countries
#>   <chr>         <chr>  <chr>       <chr>    <chr>      <int>     <int>     <int>
#> 1 v2elvotbuy    Elect… How much p… osp, or… NA          1789      2025       198
#> 2 v2xel_frefair Clean… How free a… 3C, 4C,… v2xe…       1789      2025       202
#> 3 v2xnp_client  Clien… Extent of … NA       v2xn…       1789      2025       200

# Civil liberties: the index, and in `group`, the group with its components
searchdem("civil liberties")
#> # A tibble: 20 × 8
#>    tag           name  description versions group first_year last_year countries
#>    <chr>         <chr> <chr>       <chr>    <chr>      <int>     <int>     <int>
#>  1 v2cademmob    Mobi… How often … osp, or… NA          1900      2025       180
#>  2 v2clacjust    Soci… Whether po… osp, or… NA          1789      2025       200
#>  3 v2clgencl     Gend… Whether wo… osp, or… NA          1900      2023       179
#>  4 v2clgeocl     Urba… Whether ru… osp, or… NA          1900      2023       179
#>  5 v2clpolcl     Poli… Whether su… osp, or… NA          1900      2023       179
#>  6 v2clrgstch    Stro… Which kind… 22 opti… NA          1900      2025       180
#>  7 v2clrgunev    Subn… How much g… osp, or… NA          1789      2025       200
#>  8 v2clrgwkch    Weak… Which kind… 22 opti… NA          1900      2025       180
#>  9 v2clsnlpct    Weak… Percentage… mean     NA          1900      2025       181
#> 10 v2clsocgrp    Soci… Whether et… osp, or… NA          1789      2025       200
#> 11 v2x_civlib    Civi… Index of c… 3C, 4C,… v2x_…       1789      2025       201
#> 12 v2x_clpol     Poli… Index of p… 3C, 4C,… v2x_…       1789      2025       202
#> 13 v2x_clpriv    Priv… Index of p… 3C, 4C,… v2x_…       1789      2025       201
#> 14 v2x_gencl     Wome… Index of w… 3C, 4C,… v2x_…       1789      2025       200
#> 15 v2x_gender    Wome… Index of w… 3C, 4C,… v2x_…       1789      2025       194
#> 16 v2x_libdem    Libe… Index of l… 3C, 4C,… v2x_…       1789      2025       200
#> 17 v2x_liberal   Libe… Index of h… 3C, 4C,… v2x_…       1789      2025       200
#> 18 v2xpe_exlgeo  Excl… Index of e… NA       v2xp…       1900      2023       179
#> 19 v2xpe_exlpol  Excl… Index of e… NA       v2xp…       1900      2023       179
#> 20 v2xpe_exlsoc… Excl… Index of e… NA       v2xp…       1900      2023       179

# The civil liberties index and its components
searchdem("v2x_civlib_all")
#> # A tibble: 30 × 8
#>    tag        name     description versions group first_year last_year countries
#>    <chr>      <chr>    <chr>       <chr>    <chr>      <int>     <int>     <int>
#>  1 v2clacfree Freedom… How free s… osp, or… NA          1789      2025       202
#>  2 v2cldiscm  Freedom… How freely… osp, or… NA          1789      2025       202
#>  3 v2cldiscw  Freedom… How freely… osp, or… NA          1789      2025       202
#>  4 v2cldmovem Freedom… How freely… osp, or… NA          1789      2025       201
#>  5 v2cldmovew Freedom… How freely… osp, or… NA          1789      2025       201
#>  6 v2clfmove  Freedom… How freely… osp, or… NA          1789      2025       201
#>  7 v2clkill   Freedom… How far pe… osp, or… NA          1789      2025       201
#>  8 v2clprptym Propert… How widely… osp, or… NA          1789      2025       200
#>  9 v2clprptyw Propert… How widely… osp, or… NA          1789      2025       200
#> 10 v2clrelig  Freedom… How freely… osp, or… NA          1789      2025       201
#> # ℹ 20 more rows

# Fetch what you found
fetchdem(searchdem("bribe")$tag, start_year = 2000)
#> # A tibble: 4,636 × 15
#>    country_name country_text_id country_id  year v2exbribe v2excrptps v2jucorrdc
#>    <chr>        <chr>                <int> <int>     <dbl>      <dbl>      <dbl>
#>  1 Mexico       MEX                      3  2000    -0.194     -0.137     -0.544
#>  2 Mexico       MEX                      3  2001    -0.157     -0.137     -0.544
#>  3 Mexico       MEX                      3  2002    -0.157     -0.137     -0.544
#>  4 Mexico       MEX                      3  2003    -0.157     -0.172     -0.544
#>  5 Mexico       MEX                      3  2004    -0.157     -0.172     -0.544
#>  6 Mexico       MEX                      3  2005    -0.157     -0.172     -0.544
#>  7 Mexico       MEX                      3  2006    -0.193     -0.098     -0.544
#>  8 Mexico       MEX                      3  2007    -0.193     -0.098     -0.544
#>  9 Mexico       MEX                      3  2008    -0.193     -0.098     -0.544
#> 10 Mexico       MEX                      3  2009    -0.193     -0.098     -0.544
#> # ℹ 4,626 more rows
#> # ℹ 8 more variables: v2lgcrrpt <dbl>, v2mecorrpt <dbl>, v2strenadm <dbl>,
#> #   v2strenarm <dbl>, v2x_corr <dbl>, v2x_execorr <dbl>, v2x_pubcorr <dbl>,
#> #   v3lgcrrpt <dbl>

# Every version of the free and fair elections variable
searchdem("v2elfrfair", versions = TRUE)
#> # A tibble: 4 × 8
#>   tag             name  description version group first_year last_year countries
#>   <chr>           <chr> <chr>       <chr>   <chr>      <int>     <int>     <int>
#> 1 v2elfrfair      Elec… Overall as… main    NA          1789      2025       198
#> 2 v2elfrfair_mean Elec… Overall as… mean    NA          1789      2025       198
#> 3 v2elfrfair_ord  Elec… Overall as… ord     NA          1789      2025       198
#> 4 v2elfrfair_osp  Elec… Overall as… osp     NA          1789      2025       198
```
