# Joining other data

Researchers may want to merge other data with the V-Dem indicators in
`vdemlite`. The full V-Dem dataset includes about 70 variables from
other sources, such as Freedom House scores, GDP, population and oil
income, but `vdemlite` leaves them out in the interest of keeping things
“lite”. The original sources are usually more up to date than what is
provided by V-Dem anyway, and users can easily get those variables from
their source and join them to V-Dem’s data by country and year. This
article shows how to do this with World Bank and other data.

``` r

library(vdemlite)
library(dplyr)
library(ggplot2)
library(countrycode)
```

## Getting the data

Fetch the V-Dem indicators you need, here the electoral democracy index
since 2000, with each country’s region for the plot below:

``` r

dem <- fetchdem("v2x_polyarchy", start_year = 2000, region = TRUE)
```

Then get the World Bank indicator. The
[WDI](https://vincentarelbundock.github.io/WDI/) package downloads World
Bank data by the indicator’s code, here `NY.GDP.PCAP.KD`, GDP per capita
in constant US dollars. Renaming the variable gives the column a shorter
and more readable name:

``` r

gdp <- WDI::WDI(indicator = c(gdp_pc = "NY.GDP.PCAP.KD"), start = 2000)
head(gdp)
#>                       country iso2c iso3c year   gdp_pc
#> 1 Africa Eastern and Southern    ZH   AFE 2025 1449.271
#> 2 Africa Eastern and Southern    ZH   AFE 2024 1432.508
#> 3 Africa Eastern and Southern    ZH   AFE 2023 1428.546
#> 4 Africa Eastern and Southern    ZH   AFE 2022 1437.091
#> 5 Africa Eastern and Southern    ZH   AFE 2021 1422.655
#> 6 Africa Eastern and Southern    ZH   AFE 2020 1398.578
```

The [wbstats](https://gshs-ornl.github.io/wbstats/) package works too:
`wbstats::wb_data(c(gdp_pc = "NY.GDP.PCAP.KD"), start_date = 2000)`. It
names the year column `date` instead of `year`.

## Three ways to join

The World Bank identifies countries by their ISO 3166 three-letter
codes, in `iso3c`. To join, V-Dem’s data need the same codes. There are
three ways to get them.

### 1. V-Dem’s own codes

V-Dem’s `country_text_id` uses ISO’s codes for every current country
except Palestine (below), so you can join on it directly, with no other
package:

``` r

dem_gdp <- dem |>
  left_join(select(gdp, iso3c, year, gdp_pc),
            by = c("country_text_id" = "iso3c", "year"))
dem_gdp
#> # A tibble: 4,636 × 7
#>    country_name country_text_id country_id region         year v2x_polyarchy gdp_pc
#>    <chr>        <chr>                <int> <fct>         <int>         <dbl>  <dbl>
#>  1 Mexico       MEX                      3 Latin America  2000         0.671  9582.
#>  2 Mexico       MEX                      3 Latin America  2001         0.681  9398.
#>  3 Mexico       MEX                      3 Latin America  2002         0.693  9242.
#>  4 Mexico       MEX                      3 Latin America  2003         0.702  9222.
#>  5 Mexico       MEX                      3 Latin America  2004         0.711  9421.
#>  6 Mexico       MEX                      3 Latin America  2005         0.711  9492.
#>  7 Mexico       MEX                      3 Latin America  2006         0.674  9814.
#>  8 Mexico       MEX                      3 Latin America  2007         0.639  9878.
#>  9 Mexico       MEX                      3 Latin America  2008         0.649  9826.
#> 10 Mexico       MEX                      3 Latin America  2009         0.65   9074.
#> # ℹ 4,626 more rows
```

[`left_join()`](https://dplyr.tidyverse.org/reference/mutate-joins.html)
keeps every V-Dem country-year and gives `NA` to those without World
Bank figures. The World Bank’s regional and income groups, such as
“Sub-Saharan Africa”, have no match in V-Dem’s data and drop out.

### 2. `countrycode()`

The [countrycode](https://vincentarelbundock.github.io/countrycode/)
package converts between country codes. It knows V-Dem’s numeric
`country_id`, as the origin `"vdem"`:

``` r

dem_gdp_cc <- dem |>
  mutate(iso3c = countrycode(country_id, origin = "vdem", destination = "iso3c",
                             custom_match = c("43" = "XKX"))) |>
  left_join(select(gdp, iso3c, year, gdp_pc), by = c("iso3c", "year"))
#> Warning: There was 1 warning in `mutate()`.
#> ℹ In argument: `iso3c = countrycode(...)`.
#> Caused by warning:
#> ! Some values were not matched unambiguously: 128, 139, 236
#> To fix unmatched values, please use the `custom_match` argument. If you think the default matching rules should be improved, please file an issue at https://github.com/vincentarelbundock/countrycode/issues
```

Kosovo (V-Dem’s country 43) has no official ISO code, so `custom_match`
gives it `XKX`, the code the World Bank and V-Dem both use. The warning
lists the countries left without a code: the West Bank (128), Somaliland
(139) and Zanzibar (236). Somaliland and Zanzibar have no ISO code,
while countrycode assigns Palestine’s code to Gaza, which leaves the
West Bank without a code (see below).

### 3. `countryname()`

countrycode’s
[`countryname()`](https://rdrr.io/pkg/countrycode/man/countryname.html)
reads country names, in many spellings and languages, and converts them
to codes:

``` r

dem_gdp_cn <- dem |>
  mutate(iso3c = countryname(country_name, destination = "iso3c"),
         iso3c = if_else(country_name == "Kosovo", "XKX", iso3c)) |>
  left_join(select(gdp, iso3c, year, gdp_pc), by = c("iso3c", "year"))
#> Warning: There was 1 warning in `mutate()`.
#> ℹ In argument: `iso3c = countryname(country_name, destination = "iso3c")`.
#> Caused by warning:
#> ! Some values were not matched unambiguously: Kosovo, Somaliland, Zanzibar
#> To fix unmatched values, please use the `custom_match` argument. If you think the default matching rules should be improved, please file an issue at https://github.com/vincentarelbundock/countrycode/issues
```

[`countryname()`](https://rdrr.io/pkg/countrycode/man/countryname.html)
has no `custom_match` argument, so the second line uses
[`if_else()`](https://dplyr.tidyverse.org/reference/if_else.html) to
give Kosovo its code. The warning lists the names it couldn’t convert.
Because it doesn’t require country codes, it also works for datasets
that have only country names.

### How the three methods differ

The three joins agree for every country but one. V-Dem codes the West
Bank and Gaza as separate units, while the World Bank reports them
together as “West Bank and Gaza”. Joining on `country_text_id` gives the
World Bank’s figures to the West Bank,
[`countrycode()`](https://rdrr.io/pkg/countrycode/man/countrycode.html)
gives them to Gaza, and
[`countryname()`](https://rdrr.io/pkg/countrycode/man/countryname.html)
gives them to both. Check these rows if they matter for your analysis.

Otherwise, the choice depends on the codes the other dataset uses:

- **ISO three-letter codes**. When the other dataset has ISO
  three-letter codes, like the World Bank’s, join on `country_text_id`.
  It is the simplest method, involving no other package and no
  conversion step.
- **Other codes**. When the dataset has other types of country codes,
  convert V-Dem’s `country_id` with
  [`countrycode()`](https://rdrr.io/pkg/countrycode/man/countrycode.html).
  Because
  [`countrycode()`](https://rdrr.io/pkg/countrycode/man/countrycode.html)
  starts from V-Dem’s numeric ids rather than names, the spelling of
  country names doesn’t matter.
- **Country names only**. When the dataset has no country codes, convert
  the names in both datasets with
  [`countryname()`](https://rdrr.io/pkg/countrycode/man/countryname.html),
  and read its warnings for the names it couldn’t convert.

Whichever you use, be sure to look at the countries left without a match
(more below).

### Using the joined data

After joining, you can happily use the data frame for your intended
analysis. For example, plotting democracy against income:

``` r

dem_gdp |>
  filter(year == 2024) |>
  ggplot(aes(x = gdp_pc, y = v2x_polyarchy, color = region)) +
  geom_point(alpha = 0.8) +
  scale_x_log10(labels = scales::label_dollar()) +
  scale_color_brewer(palette = "Dark2") +
  labs(title = "Democracy and income, 2024",
       x = "GDP per capita (constant US dollars, log scale)",
       y = "Electoral democracy index", color = "Region") +
  theme_minimal()
```

![](joining-data_files/figure-html/unnamed-chunk-8-1.png)

## Countries without a match

Some country-years get no World Bank figures. These are the ones from
the `country_text_id` join:

``` r

dem_gdp |>
  filter(is.na(gdp_pc)) |>
  count(country_name, sort = TRUE)
#> # A tibble: 15 × 2
#>    country_name             n
#>    <chr>                <int>
#>  1 North Korea             26
#>  2 Somaliland              26
#>  3 Taiwan                  26
#>  4 Zanzibar                26
#>  5 Palestine/Gaza          19
#>  6 Eritrea                 14
#>  7 Djibouti                13
#>  8 South Sudan             10
#>  9 Kosovo                   8
#> 10 Yemen                    7
#> 11 Syria                    3
#> 12 Afghanistan              1
#> 13 Cuba                     1
#> 14 Lebanon                  1
#> 15 United Arab Emirates     1
```

There are a few reasons:

- **The World Bank doesn’t cover the country.** V-Dem codes some places
  the World Bank doesn’t list separately: Taiwan, Somaliland and
  Zanzibar (which the World Bank counts as part of Somalia and
  Tanzania).
- **The World Bank has no figure for those years.** For countries such
  as North Korea, Eritrea and South Sudan, and for some years of war or
  crisis, the World Bank has no GDP estimate. Other indicators have
  other gaps. The World Bank’s figures for Kosovo, for example, start in
  2008.
- **Palestine.** The World Bank reports the West Bank and Gaza together,
  and this join gives the figures to the West Bank (see “How the three
  methods differ”).
- **Historical countries.** V-Dem covers states that no longer exist,
  such as the German Democratic Republic and the Republic of Vietnam.
  They have no ISO code, so they drop out of any join on ISO codes. This
  matters only for years before 1991.

## Datasets with other country codes or no country codes

Joining on `country_text_id` works only for data that use ISO’s
three-letter codes. Many datasets use other codes, such as the
Correlates of War’s numbers, Gleditsch and Ward’s, or ISO’s two-letter
codes, or just country names. The countrycode package handles all of
these, which makes it the more general solution.

[`countrycode()`](https://rdrr.io/pkg/countrycode/man/countrycode.html)
converts V-Dem’s `country_id` to any of the codes it knows (see
[`?countrycode::codelist`](https://rdrr.io/pkg/countrycode/man/codelist.html)),
for example the Correlates of War’s:

``` r

country_search("korea") |>
  mutate(cown = countrycode(country_id, origin = "vdem", destination = "cown"))
#> # A tibble: 2 × 7
#>   country_name country_text_id country_id region         first_year last_year  cown
#>   <chr>        <chr>                <int> <fct>               <int>     <int> <dbl>
#> 1 North Korea  PRK                     41 Asia & Pacific       1945      2025   731
#> 2 South Korea  KOR                     42 Asia & Pacific       1789      2025   732
```

Add the code the other dataset uses to `dem` this way, and join on it
and the year.

If the other dataset has only country names, convert the names on both
sides to the same code with
[`countryname()`](https://rdrr.io/pkg/countrycode/man/countryname.html),
and join on that:

``` r

dem$iso3c <- countryname(dem$country_name, "iso3c")
other$iso3c <- countryname(other$country, "iso3c")
left_join(dem, other, by = c("iso3c", "year"))
```

Joining on names directly, without converting them, would miss countries
that the two datasets spell differently, such as “Côte d’Ivoire” and
“Ivory Coast”.
[`countryname()`](https://rdrr.io/pkg/countrycode/man/countryname.html)
recognizes different spellings by matching patterns, but it does not
recognize every country name. Its warnings list the names it couldn’t
convert, which you then code by hand, as in the Kosovo example above.

## Where to get other variables

In V-Dem’s data, the variables from other sources are those whose tags
start with `e_`, apart from V-Dem’s own indices grouped into categories
(such as `e_v2x_polyarchy_3C`). The [V-Dem
Codebook](https://www.v-dem.net/data/the-v-dem-dataset/) gives the
original source of each. Some places to get them directly:

- **GDP, population, education, health, urbanization**: the World Bank’s
  [World Development
  Indicators](https://databank.worldbank.org/source/world-development-indicators),
  with WDI or wbstats as above. Search for an indicator’s code with
  `WDI::WDIsearch("gdp per capita")`.
- **GDP over the long run**: the [Maddison Project
  Database](https://www.rug.nl/ggdc/historicaldevelopment/maddison/),
  which goes back centuries and uses ISO three-letter codes.
