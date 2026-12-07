# Search V-Dem indicators

Finds V-Dem indicators by tag, name or description, or lists the
indicators in a group. Give the tags it finds to
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md).

## Usage

``` r
searchdem(pattern = NULL, forms = FALSE, version = "latest", versions)
```

## Arguments

- pattern:

  Text to search for, a group name, or `NULL` (the default) for all
  indicators.

- forms:

  If `TRUE`, list every form of a variable (`_osp`, `_ord`, `_mean`,
  ...) and every option of a multiple-selection question as its own row,
  with its own range.

- version:

  V-Dem version: `"latest"` (the default) or a specific version; three
  versions are currently available: `"v14"`, `"v15"` and `"v16"`
  (V-Dem's March 2024, 2025 and 2026 releases).

- versions:

  Deprecated: the old name of `forms`.

## Value

A data frame (printed as a tibble if the tibble package is loaded) with
`tag`, `name`, `description`, `section`, `forms` (or `form`, with
`forms = TRUE`), `group`, `scale_min`, `scale_max`, the first and last
year with data, and the number of countries with data. Mirror versions
built before a column was added have it as `NA`.

## Details

`searchdem()` reads its argument the way
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
does:

- A group name, such as `"high_level"` or `"v2x_civlib_all"` (an index
  and its components), or a multiple-selection question such as
  `"v2elsnlfc"`: the indicators
  [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
  would fetch for it. Every group is listed in
  [indicator_groups](https://eteitelbaum.github.io/vdemlite/dev/reference/indicator_groups.md).

- Anything else: a search of tags, names and descriptions, ignoring
  case. It can be a regular expression, such as `"corrupt|bribe"`.

- Nothing: every indicator.

By default each variable is one row, with its other forms (see
"Indicators and groups" in
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md))
listed in `forms`; `forms = TRUE` lists each form as its own row. A
multiple-selection question is one row under the question's name, which
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
also accepts. For an index, `group` names the group that fetches it with
all its components (`NA` for other indicators).

`description` says in a sentence what the variable measures and what
higher values mean. The descriptions were written for vdemlite: drafted
with an AI model, Claude, and checked against the V-Dem Codebook by a
second model and by hand ([how they were
made](https://github.com/eteitelbaum/vdemlite/blob/main/data-raw/descriptions/README.md)).
They summarize the codebook rather than quote it, so see the codebook
for the exact question wording and response scale.

`section` is the section of the V-Dem Codebook the variable is listed
in, such as "The media" or "Elections"; filter on it to browse a topic,
for example in `View(searchdem())`. All V-Dem's indices are in
"Indices".

`scale_min` and `scale_max` are the lowest and highest values the row's
tag can take, from the codebook's scale (not from the data, which may
never reach the ends): 0 and 1 for most indices, 0 and 4 for an answer
scale with five categories. They're `NA` where there's no fixed range:
counts, percentages, years, nominal codes and text, and the main tag of
an expert-coded variable (`v2mecenefm`), which is the measurement
model's estimate on an open-ended scale. Its other forms have a range:
list them with `forms = TRUE` (`v2mecenefm_osp`, the estimate on the
original scale, runs from 0 to 4).

For an interactive table you can sort and filter, use
`View(searchdem())` in RStudio or Positron; in an HTML document,
`DT::datatable(searchdem())` (needs the DT package).

## Examples

``` r
# Everything about corruption
searchdem("corrupt")
#> # A tibble: 13 × 11
#>    tag      name  description section forms group scale_min scale_max first_year
#>    <chr>    <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>
#>  1 v2exbri… Exec… How often … The ex… osp,… NA           NA        NA       1789
#>  2 v2excrp… Publ… How often … The ex… osp,… NA           NA        NA       1789
#>  3 v2jucor… Judi… How often … The ju… osp,… NA           NA        NA       1789
#>  4 v2jupoa… Gove… How freque… The ju… osp,… NA           NA        NA       1900
#>  5 v2lgcrr… Legi… How often … The le… osp,… NA           NA        NA       1789
#>  6 v2mecor… Medi… How often … The me… osp,… NA           NA        NA       1900
#>  7 v2x_corr Poli… Overall po… Indices 3C, … v2x_…         0         1       1789
#>  8 v2x_exe… Exec… Index of c… Indices 3C, … v2x_…         0         1       1789
#>  9 v2x_neo… Neop… Index of n… Indices NA    v2x_…         0         1       1789
#> 10 v2x_pub… Publ… Index of h… Indices 3C, … v2x_…         0         1       1789
#> 11 v2x_rule Rule… Index of f… Indices NA    v2x_…         0         1       1789
#> 12 v2xnp_r… Regi… Index of h… Indices NA    v2xn…         0         1       1789
#> 13 v3lgcrr… Legi… How often … Histor… osp,… NA           NA        NA       1789
#> # ℹ 2 more variables: last_year <int>, countries <int>

# Search by concept: descriptions use plain words, not only V-Dem's own
searchdem("vote buying")
#> # A tibble: 3 × 11
#>   tag       name  description section forms group scale_min scale_max first_year
#>   <chr>     <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>
#> 1 v2elvotb… Elec… How much p… Electi… osp,… NA           NA        NA       1789
#> 2 v2xel_fr… Clea… How free a… Indices 3C, … v2xe…         0         1       1789
#> 3 v2xnp_cl… Clie… Extent of … Indices NA    v2xn…         0         1       1789
#> # ℹ 2 more variables: last_year <int>, countries <int>

# Civil liberties: the index, and in `group`, the group with its components
searchdem("civil liberties")
#> # A tibble: 20 × 11
#>    tag      name  description section forms group scale_min scale_max first_year
#>    <chr>    <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>
#>  1 v2cadem… Mobi… How often … Civic … osp,… NA           NA        NA       1900
#>  2 v2clacj… Soci… Whether po… Civil … osp,… NA           NA        NA       1789
#>  3 v2clgen… Gend… Whether wo… Exclus… osp,… NA           NA        NA       1900
#>  4 v2clgeo… Urba… Whether ru… Exclus… osp,… NA           NA        NA       1900
#>  5 v2clpol… Poli… Whether su… Exclus… osp,… NA           NA        NA       1900
#>  6 v2clrgs… Stro… Which kind… Civil … 22 o… NA            0         1       1900
#>  7 v2clrgu… Subn… How much g… Civil … osp,… NA           NA        NA       1789
#>  8 v2clrgw… Weak… Which kind… Civil … 22 o… NA            0         1       1900
#>  9 v2clsnl… Weak… Percentage… Civil … mean  NA           NA        NA       1900
#> 10 v2clsoc… Soci… Whether et… Civil … osp,… NA           NA        NA       1789
#> 11 v2x_civ… Civi… Index of c… Indices 3C, … v2x_…         0         1       1789
#> 12 v2x_clp… Poli… Index of p… Indices 3C, … v2x_…         0         1       1789
#> 13 v2x_clp… Priv… Index of p… Indices 3C, … v2x_…         0         1       1789
#> 14 v2x_gen… Wome… Index of w… Indices 3C, … v2x_…         0         1       1789
#> 15 v2x_gen… Wome… Index of w… Indices 3C, … v2x_…         0         1       1789
#> 16 v2x_lib… Libe… Index of l… Indices 3C, … v2x_…         0         1       1789
#> 17 v2x_lib… Libe… Index of h… Indices 3C, … v2x_…         0         1       1789
#> 18 v2xpe_e… Excl… Index of e… Indices NA    v2xp…         0         1       1900
#> 19 v2xpe_e… Excl… Index of e… Indices NA    v2xp…         0         1       1900
#> 20 v2xpe_e… Excl… Index of e… Indices NA    v2xp…         0         1       1900
#> # ℹ 2 more variables: last_year <int>, countries <int>

# The civil liberties index and its components
searchdem("v2x_civlib_all")
#> # A tibble: 30 × 11
#>    tag      name  description section forms group scale_min scale_max first_year
#>    <chr>    <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>
#>  1 v2clacf… Free… How free s… Civil … osp,… NA           NA        NA       1789
#>  2 v2cldis… Free… How freely… Civil … osp,… NA           NA        NA       1789
#>  3 v2cldis… Free… How freely… Civil … osp,… NA           NA        NA       1789
#>  4 v2cldmo… Free… How freely… Civil … osp,… NA           NA        NA       1789
#>  5 v2cldmo… Free… How freely… Civil … osp,… NA           NA        NA       1789
#>  6 v2clfmo… Free… How freely… Civil … osp,… NA           NA        NA       1789
#>  7 v2clkill Free… How far pe… Civil … osp,… NA           NA        NA       1789
#>  8 v2clprp… Prop… How widely… Civil … osp,… NA           NA        NA       1789
#>  9 v2clprp… Prop… How widely… Civil … osp,… NA           NA        NA       1789
#> 10 v2clrel… Free… How freely… Civil … osp,… NA           NA        NA       1789
#> # ℹ 20 more rows
#> # ℹ 2 more variables: last_year <int>, countries <int>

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

# Browse a topic: the codebook's section on the media
media <- searchdem()
media[media$section %in% "The media", ]
#> # A tibble: 10 × 11
#>    tag      name  description section forms group scale_min scale_max first_year
#>    <chr>    <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>
#>  1 v2mebias Medi… How fairly… The me… osp,… NA           NA        NA       1789
#>  2 v2mecen… Inte… How much t… The me… osp,… NA           NA        NA       1993
#>  3 v2mecen… Inte… Whether th… The me… osp,… NA           NA        NA       1993
#>  4 v2mecen… Gove… How much t… The me… osp,… NA           NA        NA       1789
#>  5 v2mecor… Medi… How often … The me… osp,… NA           NA        NA       1900
#>  6 v2mecrit Prin… How many m… The me… osp,… NA           NA        NA       1789
#>  7 v2mefem… Fema… Estimated … The me… mean  NA           NA        NA       1900
#>  8 v2mehar… Hara… How often … The me… osp,… NA           NA        NA       1789
#>  9 v2meran… Prin… How broadl… The me… osp,… NA           NA        NA       1789
#> 10 v2meslf… Medi… How much j… The me… osp,… NA           NA        NA       1789
#> # ℹ 2 more variables: last_year <int>, countries <int>

# Every form of the free and fair elections variable, each with its range
searchdem("v2elfrfair", forms = TRUE)
#> # A tibble: 4 × 11
#>   tag       name  description section form  group scale_min scale_max first_year
#>   <chr>     <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>
#> 1 v2elfrfa… Elec… Overall as… Electi… main  NA           NA        NA       1789
#> 2 v2elfrfa… Elec… Overall as… Electi… mean  NA            0         4       1789
#> 3 v2elfrfa… Elec… Overall as… Electi… ord   NA            0         4       1789
#> 4 v2elfrfa… Elec… Overall as… Electi… osp   NA            0         4       1789
#> # ℹ 2 more variables: last_year <int>, countries <int>
```
