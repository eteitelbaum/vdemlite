# Summarize a V-Dem indicator by country

Summary statistics for one indicator, for each country and for all the
countries together: how many years have a value, the share of years
missing, and the mean, standard deviation, minimum, median and maximum.
A quick way to see an indicator's coverage and range before using it.

## Usage

``` r
summarizedem(
  indicator,
  start_year = NULL,
  end_year = NULL,
  countries = NULL,
  version = "latest"
)
```

## Arguments

- indicator:

  One V-Dem tag, such as `"v2x_polyarchy"`. Find tags with
  [`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md).

- start_year, end_year:

  First and last year. Default: all years with data (1789 to the most
  recent year).

- countries:

  Countries, by V-Dem's three-letter code (`country_text_id`, such as
  `"SWE"`) or name (`"Sweden"`), ignoring case. Find them with
  [`country_search()`](https://eteitelbaum.github.io/vdemlite/dev/reference/country_search.md).
  Regions work too, for all their countries (see "Regions"). Mix them as
  you like: `c("Sub-Saharan Africa", "FRA")`. Default: all countries.

- version:

  V-Dem version: `"latest"` (the default) or a specific version; three
  versions are currently available: `"v14"`, `"v15"` and `"v16"`
  (V-Dem's March 2024, 2025 and 2026 releases).

## Value

A data frame (printed as a tibble if the tibble package is loaded) with
one row for all the countries together (`country_name` "All countries")
and one per country: `country_name`, `country_text_id`, `years` (years
with a value), `missing_pct`, `unique` (number of distinct values),
`mean`, `sd`, `min`, `median` and `max`. The indicator's tag and name
and the years are in the attributes `indicator`, `name` and `years`, and
in a message.

## Details

Missing years are counted against the years each country is in the V-Dem
dataset (East Germany, for instance, only until 1990). A country V-Dem
covers in the years asked for but with no values for the indicator is
kept, as 100% missing; a country V-Dem doesn't cover in those years is
left out.

For a formatted table, pass the result to `gt::gt()` or
[`DT::datatable()`](https://rdrr.io/pkg/DT/man/datatable.html) (these
need the gt or DT package).

## Examples

``` r
# The liberal democracy index, all countries and years
summarizedem("v2x_libdem")
#> Liberal democracy index (v2x_libdem), 1789-2025, 202 countries
#> # A tibble: 203 × 10
#>    country_name  country_text_id years missing_pct unique   mean     sd   min
#>    <chr>         <chr>           <int>       <dbl>  <int>  <dbl>  <dbl> <dbl>
#>  1 All countries NA              25709       8.48     887 0.222  0.231  0.005
#>  2 Afghanistan   AFG               237       0         49 0.0506 0.0411 0.011
#>  3 Albania       ALB               112       1.75      58 0.177  0.154  0.029
#>  4 Algeria       DZA               126       0         44 0.104  0.0358 0.035
#>  5 Angola        AGO               126       0         30 0.0559 0.0366 0.034
#>  6 Argentina     ARG               237       0        111 0.266  0.194  0.047
#>  7 Armenia       ARM                36       0         31 0.281  0.121  0.172
#>  8 Australia     AUS               235       0.844     93 0.549  0.271  0.084
#>  9 Austria       AUT               218       5.63      85 0.375  0.305  0.043
#> 10 Azerbaijan    AZE                36       0         25 0.0769 0.0265 0.053
#> # ℹ 193 more rows
#> # ℹ 2 more variables: median <dbl>, max <dbl>

# The electoral democracy index for the BRICS, 2000-2020
summarizedem("v2x_polyarchy", start_year = 2000, end_year = 2020,
             countries = c("BRA", "RUS", "IND", "CHN", "ZAF"))
#> Electoral democracy index (v2x_polyarchy), 2000-2020, 5 countries
#> # A tibble: 6 × 10
#>   country_name  country_text_id years missing_pct unique   mean      sd   min
#>   <chr>         <chr>           <int>       <dbl>  <int>  <dbl>   <dbl> <dbl>
#> 1 All countries NA                105           0     78 0.524  0.291   0.075
#> 2 Brazil        BRA                21           0     15 0.835  0.0583  0.691
#> 3 China         CHN                21           0     12 0.0904 0.00962 0.075
#> 4 India         IND                21           0     17 0.637  0.113   0.39 
#> 5 Russia        RUS                21           0     20 0.302  0.0410  0.255
#> 6 South Africa  ZAF                21           0     14 0.758  0.0188  0.719
#> # ℹ 2 more variables: median <dbl>, max <dbl>
```
