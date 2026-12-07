# Find V-Dem countries and their codes

Lists the countries in the V-Dem dataset, with their codes, regions and
the years they cover, or those whose name or code matches a search. Use
the names or codes in
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)'s
`countries`.

## Usage

``` r
country_search(pattern = NULL, version = "latest")
```

## Arguments

- pattern:

  Text to search for in country names and codes, ignoring case and
  accents. It can be a regular expression, such as `"^south"`. Default:
  all countries.

- version:

  V-Dem version: `"latest"` (the default) or a specific version; three
  versions are currently available: `"v14"`, `"v15"` and `"v16"`
  (V-Dem's March 2024, 2025 and 2026 releases).

## Value

A data frame (printed as a tibble if the tibble package is loaded) with
one row per country, sorted by name: `country_name`, `country_text_id`,
`country_id`, `region` (a factor, in V-Dem's order), and `first_year`
and `last_year` with data.

## Details

V-Dem includes historical states (Baden, the Papal States, the German
Democratic Republic) and territories (Hong Kong, Somaliland, Zanzibar),
so some countries cover only part of the period. Regions are V-Dem's six
politico-geographic regions (`e_regionpol_6C`), as in its Democracy
Reports, with short labels; see "Regions" in
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
for V-Dem's full names.

## Examples

``` r
# All countries
country_search()
#> # A tibble: 202 × 6
#>    country_name country_text_id country_id region           first_year last_year
#>    <chr>        <chr>                <int> <fct>                 <int>     <int>
#>  1 Afghanistan  AFG                     36 Asia & Pacific         1789      2025
#>  2 Albania      ALB                     12 E. Europe & C. …       1912      2025
#>  3 Algeria      DZA                    103 MENA                   1900      2025
#>  4 Angola       AGO                    104 Sub-Saharan Afr…       1900      2025
#>  5 Argentina    ARG                     37 Latin America          1789      2025
#>  6 Armenia      ARM                    105 E. Europe & C. …       1990      2025
#>  7 Australia    AUS                     67 W. Europe & N. …       1789      2025
#>  8 Austria      AUT                    144 W. Europe & N. …       1789      2025
#>  9 Azerbaijan   AZE                    106 E. Europe & C. …       1990      2025
#> 10 Baden        BDN                    349 W. Europe & N. …       1789      1871
#> # ℹ 192 more rows

# Countries with "korea" in their name
country_search("korea")
#> # A tibble: 2 × 6
#>   country_name country_text_id country_id region         first_year last_year
#>   <chr>        <chr>                <int> <fct>               <int>     <int>
#> 1 North Korea  PRK                     41 Asia & Pacific       1945      2025
#> 2 South Korea  KOR                     42 Asia & Pacific       1789      2025

# The countries in a region
ctry <- country_search()
ctry[ctry$region == "Sub-Saharan Africa", ]
#> # A tibble: 51 × 6
#>    country_name           country_text_id country_id region first_year last_year
#>    <chr>                  <chr>                <int> <fct>       <int>     <int>
#>  1 Angola                 AGO                    104 Sub-S…       1900      2025
#>  2 Benin                  BEN                     52 Sub-S…       1900      2025
#>  3 Botswana               BWA                     68 Sub-S…       1900      2025
#>  4 Burkina Faso           BFA                     54 Sub-S…       1919      2025
#>  5 Burundi                BDI                     69 Sub-S…       1916      2025
#>  6 Cameroon               CMR                    108 Sub-S…       1961      2025
#>  7 Cape Verde             CPV                     70 Sub-S…       1900      2025
#>  8 Central African Repub… CAF                     71 Sub-S…       1920      2025
#>  9 Chad                   TCD                    109 Sub-S…       1920      2025
#> 10 Comoros                COM                    153 Sub-S…       1900      2025
#> # ℹ 41 more rows
```
