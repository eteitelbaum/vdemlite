# Search V-Dem indicators

Finds V-Dem indicators by tag or name, or lists the indicators in a
group. Give the tags it finds to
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
`tag`, `name`, `versions` (or `version`, with `versions = TRUE`),
`group`, the first and last year with data, and the number of countries
with data.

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

- Anything else: a search of tags and names, ignoring case. It can be a
  regular expression, such as `"corrupt|bribe"`.

- Nothing: every indicator.

By default each variable is one row, with its other versions (see
"Indicators and groups" in
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md))
listed in `versions`. A multiple-selection question is one row under the
question's name, which
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
also accepts. For an index, `group` names the group that fetches it with
all its components (`NA` for other indicators).

For an interactive table you can sort and filter, use
`View(searchdem())` in RStudio or Positron; in an HTML document,
`DT::datatable(searchdem())` (needs the DT package).

## Examples

``` r
# Everything about corruption
searchdem("corrupt")
#> # A tibble: 10 × 7
#>    tag           name              versions group first_year last_year countries
#>    <chr>         <chr>             <chr>    <chr>      <int>     <int>     <int>
#>  1 v2exbribe     Executive briber… osp, or… NA          1789      2025       200
#>  2 v2excrptps    Public sector co… osp, or… NA          1789      2025       200
#>  3 v2jucorrdc    Judicial corrupt… osp, or… NA          1789      2025       200
#>  4 v2lgcrrpt     Legislature corr… osp, or… NA          1789      2025       197
#>  5 v2mecorrpt    Media corrupt     osp, or… NA          1900      2025       183
#>  6 v2x_corr      Political corrup… 3C, 4C,… v2x_…       1789      2025       200
#>  7 v2x_execorr   Executive corrup… 3C, 4C,… v2x_…       1789      2025       200
#>  8 v2x_pubcorr   Public sector co… 3C, 4C,… v2x_…       1789      2025       200
#>  9 v2xnp_regcorr Regime corruption NA       v2xn…       1789      2025       200
#> 10 v3lgcrrpt     Legislature corr… osp, or… NA          1789      2010        79

# Civil liberties: the index, and in `group`, the group with its components
searchdem("civil liberties")
#> # A tibble: 12 × 7
#>    tag        name                 versions group first_year last_year countries
#>    <chr>      <chr>                <chr>    <chr>      <int>     <int>     <int>
#>  1 v2clgencl  "Gender equality in… osp, or… NA          1900      2023       179
#>  2 v2clgeocl  "Urban-rural locati… osp, or… NA          1900      2023       179
#>  3 v2clpolcl  "Political group eq… osp, or… NA          1900      2023       179
#>  4 v2clrgstch "Stronger civil lib… 22 opti… NA          1900      2025       180
#>  5 v2clrgunev "Subnational civil … osp, or… NA          1789      2025       200
#>  6 v2clrgwkch "Weaker civil liber… 22 opti… NA          1900      2025       180
#>  7 v2clsnlpct "Weaker civil liber… mean     NA          1900      2025       181
#>  8 v2clsocgrp "Social group equal… osp, or… NA          1789      2025       200
#>  9 v2x_civlib "Civil liberties in… 3C, 4C,… v2x_…       1789      2025       201
#> 10 v2x_clpol  "Political civil li… 3C, 4C,… v2x_…       1789      2025       202
#> 11 v2x_clpriv "Private civil libe… 3C, 4C,… v2x_…       1789      2025       201
#> 12 v2x_gencl  "Women civil libert… 3C, 4C,… v2x_…       1789      2025       200

# The civil liberties index and its components
searchdem("v2x_civlib_all")
#> # A tibble: 30 × 7
#>    tag        name                 versions group first_year last_year countries
#>    <chr>      <chr>                <chr>    <chr>      <int>     <int>     <int>
#>  1 v2clacfree Freedom of academic… osp, or… NA          1789      2025       202
#>  2 v2cldiscm  Freedom of discussi… osp, or… NA          1789      2025       202
#>  3 v2cldiscw  Freedom of discussi… osp, or… NA          1789      2025       202
#>  4 v2cldmovem Freedom of domestic… osp, or… NA          1789      2025       201
#>  5 v2cldmovew Freedom of domestic… osp, or… NA          1789      2025       201
#>  6 v2clfmove  Freedom of foreign … osp, or… NA          1789      2025       201
#>  7 v2clkill   Freedom from politi… osp, or… NA          1789      2025       201
#>  8 v2clprptym Property rights for… osp, or… NA          1789      2025       200
#>  9 v2clprptyw Property rights for… osp, or… NA          1789      2025       200
#> 10 v2clrelig  Freedom of religion  osp, or… NA          1789      2025       201
#> # ℹ 20 more rows

# Fetch what you found
fetchdem(searchdem("bribe")$tag, start_year = 2000)
#> # A tibble: 4,635 × 5
#>    country_name country_text_id country_id  year v2exbribe
#>    <chr>        <chr>                <int> <int>     <dbl>
#>  1 Mexico       MEX                      3  2000    -0.194
#>  2 Mexico       MEX                      3  2001    -0.157
#>  3 Mexico       MEX                      3  2002    -0.157
#>  4 Mexico       MEX                      3  2003    -0.157
#>  5 Mexico       MEX                      3  2004    -0.157
#>  6 Mexico       MEX                      3  2005    -0.157
#>  7 Mexico       MEX                      3  2006    -0.193
#>  8 Mexico       MEX                      3  2007    -0.193
#>  9 Mexico       MEX                      3  2008    -0.193
#> 10 Mexico       MEX                      3  2009    -0.193
#> # ℹ 4,625 more rows

# Every version of the free and fair elections variable
searchdem("v2elfrfair", versions = TRUE)
#> # A tibble: 4 × 7
#>   tag             name              version group first_year last_year countries
#>   <chr>           <chr>             <chr>   <chr>      <int>     <int>     <int>
#> 1 v2elfrfair      Election free an… main    NA          1789      2025       198
#> 2 v2elfrfair_mean Election free an… mean    NA          1789      2025       198
#> 3 v2elfrfair_ord  Election free an… ord     NA          1789      2025       198
#> 4 v2elfrfair_osp  Election free an… osp     NA          1789      2025       198
```
