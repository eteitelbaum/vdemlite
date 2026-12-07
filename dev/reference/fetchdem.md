# Fetch V-Dem indicators

Downloads V-Dem indicators from the vdemlite mirror of the V-Dem
Country-Year dataset and returns them for the countries and years you
ask for, one column per indicator (or one row per value, with
`wide = FALSE`). Each indicator is downloaded once and kept on your
computer, so asking again is fast and works offline; see
[`cleardem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/cleardem.md).

## Usage

``` r
fetchdem(
  indicators = NULL,
  start_year = NULL,
  end_year = NULL,
  countries = NULL,
  wide = TRUE,
  region = FALSE,
  latest = NULL,
  hilo = FALSE,
  sd = FALSE,
  min_coders = NULL,
  version = "latest"
)
```

## Arguments

- indicators:

  V-Dem tags, group names, or both (see "Indicators and groups"). Search
  for them with
  [`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md).
  Name a tag to rename its column (see "Renaming").

- start_year, end_year:

  First and last year. Default: all years with data (1789 to the most
  recent year).

- countries:

  Countries, by V-Dem's three-letter code (`country_text_id`, such as
  `"SWE"`) or name (`"Sweden"`), ignoring case. Find them with
  [`country_search()`](https://eteitelbaum.github.io/vdemlite/dev/reference/country_search.md).
  Regions work too, for all their countries (see "Regions"). Mix them as
  you like: `c("Sub-Saharan Africa", "FRA")`. Default: all countries.

- wide:

  If `TRUE` (the default), one row per country-year and one column per
  indicator. If `FALSE`, one row per country, year and indicator, with
  columns `indicator` and `value`. Text indicators (such as names of
  heads of state) can't share the `value` column with numbers: fetch
  them separately or use `wide = TRUE`.

- region:

  If `TRUE`, add a `region` column: the country's region (see
  "Regions"), as a factor with the six regions in V-Dem's order.

- latest:

  A number of years, such as `1`: for each country and indicator, only
  the most recent years with a value, within `start_year` and
  `end_year`. Countries' data end in different years (East Germany in
  1990, for instance), so combine it with `start_year` to leave out old
  values: `start_year = 2015, latest = 1` gives each country's most
  recent value since 2015.

- hilo:

  If `TRUE`, add the lower and upper bounds `codelow` and `codehigh`
  (see "Uncertainty"), as `<tag>_codelow` and `<tag>_codehigh` in wide
  format.

- sd:

  If `TRUE`, add the posterior standard deviation, as `<tag>_sd` in wide
  format.

- min_coders:

  Keep only values from at least this many coders (see "Number of
  coders"). Default: all values.

- version:

  V-Dem version: `"latest"` (the default) or a specific version; three
  versions are currently available: `"v14"`, `"v15"` and `"v16"`
  (V-Dem's March 2024, 2025 and 2026 releases).

## Value

A data frame (printed as a tibble if the tibble package is loaded) with
`country_name`, `country_text_id`, `country_id` (and `region`, if asked)
and `year`, then the indicators. Country-years with no value for any
requested indicator are left out.

## Indicators and groups

`indicators` takes V-Dem tags (`"v2x_polyarchy"`), named groups of
indicators, or both. Groups follow V-Dem's structure of indices:

- `"high_level"`: the five high-level democracy indices (electoral,
  liberal, participatory, deliberative and egalitarian).

- `"mid_level"`, `"lower_level"`, `"indicator"`: every index or
  indicator at that level of the democracy indices (V-Dem's levels).

- `"other_indices"`: V-Dem's other indices, such as accountability,
  corruption and Regimes of the World.

- `"<index>_all"`, such as `"v2x_libdem_all"`: an index and every index
  and indicator that goes into it.

- Topics: `"civic_space"`, `"academic_space"`, `"citizen_engagement"`,
  `"legitimation"`, `"mass_mobilization"` (spaces work too:
  `"civic space"`), and from v16, `"indoctrination"` (V-Dem's
  indoctrination indices and their questions).

- A multiple-selection question, such as `"v2elsnlfc"`: all of its
  answer options (`v2elsnlfc_0`, `v2elsnlfc_1`, ...).

Each version's groups follow its own *Structure of Aggregation*. Every
group is listed, with what it holds, in
[indicator_groups](https://eteitelbaum.github.io/vdemlite/dev/reference/indicator_groups.md).
[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md)
shows an index's group in its `group` column, and `searchdem("<group>")`
lists a group's indicators.

Expert-coded variables come in several forms, each its own tag: the
measurement model estimate (`v2elfrfair`), the estimate on the original
scale (`v2elfrfair_osp`), the most likely category (`v2elfrfair_ord`)
and the average of the coders' answers (`v2elfrfair_mean`). Third-party
variables (V-Dem's "Others" section, such as Freedom House or World Bank
data) aren't in the mirror.

## Renaming

Name an indicator to give its column that name:
`fetchdem(c(polyarchy = "v2x_polyarchy", "v2x_libdem"))` returns columns
`polyarchy` and `v2x_libdem`. Its bounds and standard deviation follow
the new name (`polyarchy_codelow`, `polyarchy_sd`), and with
`wide = FALSE` the new name is in the `indicator` column. Groups can't
be renamed, since they hold several indicators, and a new name can't be
one the result already uses (such as `year`).

## Regions

V-Dem's six politico-geographic regions (`e_regionpol_6C`), as in its
Democracy Reports. Give V-Dem's names in `countries`; the `region`
column uses short labels, which fit in a plot's legend (`countries`
takes those too):

|  |  |
|----|----|
| V-Dem's name | Label in the `region` column |
| Eastern Europe and Central Asia (with Mongolia and the German Democratic Republic) | E. Europe & C. Asia |
| Latin America and the Caribbean | Latin America |
| The Middle East and North Africa (with Israel and Turkiye) | MENA |
| Sub-Saharan Africa | Sub-Saharan Africa |
| Western Europe and North America (with Cyprus, Australia and New Zealand) | W. Europe & N. America |
| Asia and Pacific | Asia & Pacific |

## Uncertainty

`hilo = TRUE` adds V-Dem's `codelow` and `codehigh`: the interval
holding 68% of the measurement model's posterior (70% for `_ord` forms),
roughly plus or minus one standard deviation. **They are not 95%
confidence intervals.** For those, use `sd = TRUE`, the posterior
standard deviation.

## Number of coders

`min_coders` keeps only values from at least that many expert coders. It
applies to expert-coded variables and all their forms; indices and other
measures have no coder count and are kept as they are. V-Dem advises
against estimates from 3 or fewer coders and recommends 5 or more, but
that advice fits the contemporary data: most historical values (before
1900) come from one coder, so `min_coders = 4` drops nearly all of them.

Election variables are coded in election years, and V-Dem repeats the
value in the years until the next election. Those years are judged by
the coders of the election the value comes from.

## Examples

``` r
# Electoral democracy index for all countries, 1980-2020
polyarchy <- fetchdem("v2x_polyarchy", start_year = 1980, end_year = 2020)

# Electoral democracy and clean elections for the USA and Sweden, with bounds
fetchdem(c("v2x_polyarchy", "v2xel_frefair"), start_year = 2000,
         countries = c("USA", "Sweden"), hilo = TRUE)
#> # A tibble: 52 × 10
#>    country_name country_text_id country_id  year v2x_polyarchy
#>    <chr>        <chr>                <int> <int>         <dbl>
#>  1 Sweden       SWE                      5  2000         0.909
#>  2 Sweden       SWE                      5  2001         0.909
#>  3 Sweden       SWE                      5  2002         0.91 
#>  4 Sweden       SWE                      5  2003         0.911
#>  5 Sweden       SWE                      5  2004         0.911
#>  6 Sweden       SWE                      5  2005         0.911
#>  7 Sweden       SWE                      5  2006         0.912
#>  8 Sweden       SWE                      5  2007         0.914
#>  9 Sweden       SWE                      5  2008         0.914
#> 10 Sweden       SWE                      5  2009         0.914
#> # ℹ 42 more rows
#> # ℹ 5 more variables: v2x_polyarchy_codelow <dbl>,
#> #   v2x_polyarchy_codehigh <dbl>, v2xel_frefair <dbl>,
#> #   v2xel_frefair_codelow <dbl>, v2xel_frefair_codehigh <dbl>

# All of Latin America, with each country's region
fetchdem("v2x_polyarchy", start_year = 2020,
         countries = "Latin America and the Caribbean", region = TRUE)
#> # A tibble: 150 × 6
#>    country_name country_text_id country_id region         year v2x_polyarchy
#>    <chr>        <chr>                <int> <fct>         <int>         <dbl>
#>  1 Mexico       MEX                      3 Latin America  2020         0.664
#>  2 Mexico       MEX                      3 Latin America  2021         0.624
#>  3 Mexico       MEX                      3 Latin America  2022         0.584
#>  4 Mexico       MEX                      3 Latin America  2023         0.548
#>  5 Mexico       MEX                      3 Latin America  2024         0.496
#>  6 Mexico       MEX                      3 Latin America  2025         0.469
#>  7 Suriname     SUR                      4 Latin America  2020         0.754
#>  8 Suriname     SUR                      4 Latin America  2021         0.761
#>  9 Suriname     SUR                      4 Latin America  2022         0.781
#> 10 Suriname     SUR                      4 Latin America  2023         0.764
#> # ℹ 140 more rows

# Shorter column names
fetchdem(c(polyarchy = "v2x_polyarchy", libdem = "v2x_libdem"),
         start_year = 2020, countries = "SWE")
#> # A tibble: 6 × 6
#>   country_name country_text_id country_id  year polyarchy libdem
#>   <chr>        <chr>                <int> <int>     <dbl>  <dbl>
#> 1 Sweden       SWE                      5  2020     0.901  0.868
#> 2 Sweden       SWE                      5  2021     0.9    0.866
#> 3 Sweden       SWE                      5  2022     0.892  0.861
#> 4 Sweden       SWE                      5  2023     0.883  0.849
#> 5 Sweden       SWE                      5  2024     0.881  0.846
#> 6 Sweden       SWE                      5  2025     0.889  0.853

# The five main democracy indices, long format
dem <- fetchdem("high_level", wide = FALSE)

# The liberal democracy index and its components for India
fetchdem("v2x_libdem_all", countries = "IND")
#> Downloading 32 files (2.3 MB) from the V-Dem mirror (v16)...
#> # A tibble: 237 × 38
#>    country_name country_text_id country_id  year v2clacjstm v2clacjstw
#>    <chr>        <chr>                <int> <int>      <dbl>      <dbl>
#>  1 India        IND                     39  1789      -2.06      -2.35
#>  2 India        IND                     39  1790      -2.06      -2.35
#>  3 India        IND                     39  1791      -2.06      -2.35
#>  4 India        IND                     39  1792      -2.06      -2.35
#>  5 India        IND                     39  1793      -2.06      -2.35
#>  6 India        IND                     39  1794      -2.06      -2.35
#>  7 India        IND                     39  1795      -2.06      -2.35
#>  8 India        IND                     39  1796      -2.06      -2.35
#>  9 India        IND                     39  1797      -2.06      -2.35
#> 10 India        IND                     39  1798      -2.06      -2.35
#> # ℹ 227 more rows
#> # ℹ 32 more variables: v2cldmovem <dbl>, v2cldmovew <dbl>, v2clfmove <dbl>,
#> #   v2clkill <dbl>, v2clprptym <dbl>, v2clprptyw <dbl>, v2clrelig <dbl>,
#> #   v2clrspct <dbl>, v2clslavef <dbl>, v2clslavem <dbl>, v2cltort <dbl>,
#> #   v2cltrnslw <dbl>, v2exrescon <dbl>, v2jucomp <dbl>, v2juhccomp <dbl>,
#> #   v2juhcind <dbl>, v2juncind <dbl>, v2lgbicam <int>, v2lginvstp <dbl>,
#> #   v2lgoppart <dbl>, v2lgotovst <dbl>, v2lgqstexp <dbl>, v2x_jucon <dbl>, …

# Each country's most recent free and fair elections score since 2015
fetchdem("v2elfrfair", start_year = 2015, latest = 1)
#> # A tibble: 172 × 5
#>    country_name  country_text_id country_id  year v2elfrfair
#>    <chr>         <chr>                <int> <int>      <dbl>
#>  1 Mexico        MEX                      3  2025      0.418
#>  2 Suriname      SUR                      4  2025      1.84 
#>  3 Sweden        SWE                      5  2025      2.03 
#>  4 Switzerland   CHE                      6  2025      1.81 
#>  5 Ghana         GHA                      7  2025      0.635
#>  6 South Africa  ZAF                      8  2025      1.52 
#>  7 Japan         JPN                      9  2025      1.92 
#>  8 Burma/Myanmar MMR                     10  2025     -3.21 
#>  9 Russia        RUS                     11  2025     -1.74 
#> 10 Albania       ALB                     12  2025     -0.452
#> # ℹ 162 more rows

# Only values from at least 5 coders
fetchdem("v2elfrfair", start_year = 2000, min_coders = 5)
#> # A tibble: 4,045 × 5
#>    country_name country_text_id country_id  year v2elfrfair
#>    <chr>        <chr>                <int> <int>      <dbl>
#>  1 Mexico       MEX                      3  2006      0.796
#>  2 Mexico       MEX                      3  2007      0.796
#>  3 Mexico       MEX                      3  2008      0.796
#>  4 Mexico       MEX                      3  2009      1.09 
#>  5 Mexico       MEX                      3  2010      1.09 
#>  6 Mexico       MEX                      3  2011      1.09 
#>  7 Mexico       MEX                      3  2012      0.857
#>  8 Mexico       MEX                      3  2013      0.857
#>  9 Mexico       MEX                      3  2014      0.857
#> 10 Mexico       MEX                      3  2015      1.07 
#> # ℹ 4,035 more rows
```
