# Get started with vdemlite

`vdemlite` gets data from the [Varieties of Democracy
(V-Dem)](https://www.v-dem.net/data/the-v-dem-dataset/) Country-Year
dataset one indicator at a time. This article shows how to find
indicators, fetch them for the countries and years you need, and use
V-Dem’s uncertainty estimates and coder counts.

``` r

library(vdemlite)
library(ggplot2)  # for the plot below
```

There are four functions:

- [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
  fetches indicators.
- [`searchdem()`](https://eteitelbaum.github.io/vdemlite/reference/searchdem.md)
  finds indicators by name or tag, and shows what a group of indicators
  holds.
- [`summarizedem()`](https://eteitelbaum.github.io/vdemlite/reference/summarizedem.md)
  summarizes one indicator by country.
- [`cleardem()`](https://eteitelbaum.github.io/vdemlite/reference/cleardem.md)
  deletes the files `vdemlite` has downloaded.

## Fetching data

Give
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
one or more V-Dem tags. Without years or countries, you get every
country and every year with data:

``` r

polyarchy <- fetchdem("v2x_polyarchy")
dim(polyarchy)
#> [1] 26954     5
range(polyarchy$year)
#> [1] 1789 2025
```

`start_year`, `end_year` and `countries` narrow it down. Countries are
V-Dem’s three-letter codes (`country_text_id`), which mostly follow ISO
3166:

``` r

fetchdem(c("v2x_polyarchy", "v2xel_frefair"),
         start_year = 2020, countries = c("USA", "SWE"))
#>                country_name country_text_id country_id year v2x_polyarchy v2xel_frefair
#> 1                    Sweden             SWE          5 2020         0.901         0.947
#> 2                    Sweden             SWE          5 2021         0.900         0.947
#> 3                    Sweden             SWE          5 2022         0.892         0.946
#> 4                    Sweden             SWE          5 2023         0.883         0.945
#> 5                    Sweden             SWE          5 2024         0.881         0.945
#> 6                    Sweden             SWE          5 2025         0.889         0.945
#> 7  United States of America             USA         20 2020         0.815         0.855
#> 8  United States of America             USA         20 2021         0.821         0.827
#> 9  United States of America             USA         20 2022         0.833         0.837
#> 10 United States of America             USA         20 2023         0.857         0.905
#> 11 United States of America             USA         20 2024         0.843         0.900
#> 12 United States of America             USA         20 2025         0.735         0.902
```

The result has one row per country-year and one column per indicator.
With `wide = FALSE` it has one row per country, year and indicator,
which suits plotting several indicators at once:

``` r

fetchdem(c("v2x_polyarchy", "v2xel_frefair"),
         start_year = 2024, countries = c("USA", "SWE"), wide = FALSE)
#>               country_name country_text_id country_id year     indicator value
#> 1                   Sweden             SWE          5 2024 v2x_polyarchy 0.881
#> 2                   Sweden             SWE          5 2024 v2xel_frefair 0.945
#> 3                   Sweden             SWE          5 2025 v2x_polyarchy 0.889
#> 4                   Sweden             SWE          5 2025 v2xel_frefair 0.945
#> 5 United States of America             USA         20 2024 v2x_polyarchy 0.843
#> 6 United States of America             USA         20 2024 v2xel_frefair 0.900
#> 7 United States of America             USA         20 2025 v2x_polyarchy 0.735
#> 8 United States of America             USA         20 2025 v2xel_frefair 0.902
```

A country-year appears only if it has a value for at least one of the
indicators you asked for.

A tag that doesn’t exist is an error, with suggestions:

``` r

fetchdem("v2x_polyarcy")
#> Error:
#> ! Not in V-Dem v16: "v2x_polyarcy".
#> For "v2x_polyarcy", did you mean "v2x_polyarchy" or "v2x_polyarchy_all" or "e_v2x_polyarchy_3C"?
#> Find tags and groups with searchdem().
```

## Finding indicators

[`searchdem()`](https://eteitelbaum.github.io/vdemlite/reference/searchdem.md)
searches the names and tags of all indicators, ignoring case:

``` r

searchdem("judicial")
#> # A data frame: 6 × 7
#>   tag        name                                      versions group first_year last_year countries
#>   <chr>      <chr>                                     <chr>    <chr>      <int>     <int>     <int>
#> 1 v2juaccnt  Judicial accountability                   osp, or… NA          1789      2025       200
#> 2 v2jucorrdc Judicial corruption decision              osp, or… NA          1789      2025       200
#> 3 v2jupurge  Judicial purges                           osp, or… NA          1900      2025       183
#> 4 v2jureform Judicial reform                           osp, or… NA          1900      2025       183
#> 5 v2jureview Judicial review                           osp, or… NA          1789      2025       200
#> 6 v2x_jucon  Judicial constraints on the executive in… 3C, 4C,… v2x_…       1789      2025       200
```

The search can be a regular expression, such as `"corrupt|bribe"`. Each
row is one variable, with:

- `versions`: its other versions (see below);
- `group`: for an index, the group that fetches it together with all its
  components;
- `first_year`, `last_year` and `countries`: its coverage.

[`searchdem()`](https://eteitelbaum.github.io/vdemlite/reference/searchdem.md)
with no search lists every variable; `View(searchdem())` opens them in
RStudio’s or Positron’s data viewer, where you can sort and filter.

## Groups of indicators

Groups fetch several indicators at once. They follow V-Dem’s structure
of indices, from its *Structure of Aggregation* document:

| Group | What it holds |
|----|----|
| `"big_5"` | The five high-level democracy indices |
| `"high_level"`, `"mid_level"`, `"lower_level"`, `"indicator"` | Every index or indicator at that level |
| `"v2x_libdem_all"`, and one for every index | The index and every index and indicator that goes into it |
| `"civic_space"`, `"academic_space"`, … | Topics |

The
[Groups](https://eteitelbaum.github.io/vdemlite/reference/indicator_groups.md)
page lists them all. Give a group to
[`searchdem()`](https://eteitelbaum.github.io/vdemlite/reference/searchdem.md)
to see what it holds:

``` r

searchdem("v2x_liberal_all")
#> # A data frame: 27 × 7
#>    tag        name                                     versions group first_year last_year countries
#>    <chr>      <chr>                                    <chr>    <chr>      <int>     <int>     <int>
#>  1 v2clacjstm Access to justice for men                osp, or… NA          1789      2025       200
#>  2 v2clacjstw Access to justice for women              osp, or… NA          1789      2025       200
#>  3 v2cldmovem Freedom of domestic movement for men     osp, or… NA          1789      2025       201
#>  4 v2cldmovew Freedom of domestic movement for women   osp, or… NA          1789      2025       201
#>  5 v2clfmove  Freedom of foreign movement              osp, or… NA          1789      2025       201
#>  6 v2clkill   Freedom from political killings          osp, or… NA          1789      2025       201
#>  7 v2clprptym Property rights for men                  osp, or… NA          1789      2025       200
#>  8 v2clprptyw Property rights for women                osp, or… NA          1789      2025       200
#>  9 v2clrelig  Freedom of religion                      osp, or… NA          1789      2025       201
#> 10 v2clrspct  Rigorous and impartial public administr… osp, or… NA          1789      2025       200
#> # ℹ 17 more rows
```

That is the liberal component index, the three indices it is built from,
and their indicators. To fetch them for India since 2000:

``` r

liberal_ind <- fetchdem("v2x_liberal_all", countries = "IND", start_year = 2000)
dim(liberal_ind)
#> [1] 26 31
```

You can mix groups and tags: `fetchdem(c("big_5", "v2x_corr"))`.

## Versions of a variable

Most of V-Dem’s variables are coded by experts, and each comes in
several versions, each with its own tag:

| Tag | Version |
|----|----|
| `v2elfrfair` | The measurement model’s estimate, on a continuous scale centered on 0. This is the one to use for most analyses |
| `v2elfrfair_osp` | The estimate converted back to the original response scale (0–4 here) |
| `v2elfrfair_ord` | The most likely answer category |
| `v2elfrfair_mean` | The plain average of the coders’ answers |

V-Dem’s indices also come as categories: `e_v2x_polyarchy_3C`, `_4C` and
`_5C`.
[`searchdem()`](https://eteitelbaum.github.io/vdemlite/reference/searchdem.md)
lists every version with `versions = TRUE`:

``` r

searchdem("v2elfrfair", versions = TRUE)
#> # A data frame: 4 × 7
#>   tag             name                   version group first_year last_year countries
#>   <chr>           <chr>                  <chr>   <chr>      <int>     <int>     <int>
#> 1 v2elfrfair      Election free and fair main    NA          1789      2025       198
#> 2 v2elfrfair_mean Election free and fair mean    NA          1789      2025       198
#> 3 v2elfrfair_ord  Election free and fair ord     NA          1789      2025       198
#> 4 v2elfrfair_osp  Election free and fair osp     NA          1789      2025       198
```

Questions where coders could pick several answers (“choose all that
apply”) have one indicator per answer. Their question name fetches all
of them: `fetchdem("v2elsnlfc")` gives `v2elsnlfc_0` (rural areas) to
`v2elsnlfc_21`.

## Each country’s most recent values

`latest = 1` keeps each country’s most recent year with a value, for
each indicator. Countries’ data end in different years, and some
countries no longer exist, so set a `start_year` too; otherwise you also
get values from long ago:

``` r

recent <- fetchdem("v2x_polyarchy", latest = 1)
table(recent$year)[1:5]
#> 
#> 1859 1860 1861 1866 1867 
#>    2    1    2    3    6

recent <- fetchdem("v2x_polyarchy", start_year = 2020, latest = 1)
table(recent$year)
#> 
#> 2025 
#>  179
```

`latest = 3` keeps the three most recent years.

## Uncertainty

V-Dem estimates its expert-coded variables and indices with a
measurement model, and reports how uncertain each estimate is.
`hilo = TRUE` adds the lower and upper bounds, `sd = TRUE` the standard
deviation:

``` r

dem <- fetchdem("v2x_libdem", start_year = 2025, hilo = TRUE,
                countries = c("USA", "HUN", "IND", "BRA", "ZAF", "POL", "TUR", "MEX"))
dem
#> # A data frame: 8 × 7
#>   country_name    country_text_id country_id  year v2x_libdem v2x_libdem_codelow v2x_libdem_codehigh
#>   <chr>           <chr>                <int> <int>      <dbl>              <dbl>               <dbl>
#> 1 Mexico          MEX                      3  2025      0.221              0.183               0.253
#> 2 South Africa    ZAF                      8  2025      0.633              0.574               0.691
#> 3 Poland          POL                     17  2025      0.645              0.584               0.705
#> 4 Brazil          BRA                     19  2025      0.704              0.65                0.759
#> 5 United States … USA                     20  2025      0.571              0.51                0.617
#> 6 India           IND                     39  2025      0.26               0.226               0.292
#> 7 Türkiye         TUR                     99  2025      0.11               0.087               0.126
#> 8 Hungary         HUN                    210  2025      0.315              0.273               0.347
```

The bounds (`codelow`, `codehigh`) hold 68% of the estimate’s posterior
distribution, about one standard deviation each side. **They are not 95%
confidence intervals.** For a 95% interval, use `sd = TRUE` and take the
estimate plus or minus 1.96 standard deviations.

``` r

ggplot(dem, aes(x = v2x_libdem, xmin = v2x_libdem_codelow, xmax = v2x_libdem_codehigh,
                y = reorder(country_name, v2x_libdem))) +
  geom_pointrange() +
  labs(title = "Liberal democracy index, 2025",
       subtitle = "With V-Dem's 68% bounds",
       x = "Liberal democracy index", y = NULL) +
  theme_minimal()
```

![](vdemlite_files/figure-html/unnamed-chunk-13-1.png)

## Number of coders

For expert-coded variables, `min_coders` keeps only values from at least
that many coders. V-Dem advises against estimates from 3 or fewer coders
and recommends 5 or more. That advice fits the contemporary data, where
most values have 5 or more coders. Before 1900, most values come from a
single coder, so a threshold of 4 drops nearly all of them:

``` r

all_years <- fetchdem("v2elfrfair")
enough <- fetchdem("v2elfrfair", min_coders = 5)
c(all = nrow(all_years), five_or_more = nrow(enough))
#>          all five_or_more 
#>        15982        10645
```

Election variables are coded in election years, and V-Dem repeats the
value in the years until the next election. Those years are judged by
the coders of the election the value comes from.

Indices have no coder count, so `min_coders` leaves them as they are
(with a message).

## Summarizing an indicator

[`summarizedem()`](https://eteitelbaum.github.io/vdemlite/reference/summarizedem.md)
gives, for each country and for all the countries together, how many
years have a value, the share missing, and the mean, standard deviation,
minimum, median and maximum:

``` r

summarizedem("v2x_polyarchy", start_year = 2000,
             countries = c("BRA", "RUS", "IND", "CHN", "ZAF"))
#> Electoral democracy index (v2x_polyarchy), 2000-2025, 5 countries
#> # A data frame: 6 × 10
#>   country_name  country_text_id years missing_pct unique   mean     sd   min median   max
#>   <chr>         <chr>           <int>       <dbl>  <int>  <dbl>  <dbl> <dbl>  <dbl> <dbl>
#> 1 All countries NA                130           0     99 0.506  0.290  0.072  0.655 0.875
#> 2 Brazil        BRA                26           0     19 0.819  0.0653 0.69   0.855 0.875
#> 3 China         CHN                26           0     16 0.0873 0.0108 0.072  0.09  0.103
#> 4 India         IND                26           0     22 0.588  0.143  0.374  0.655 0.739
#> 5 Russia        RUS                26           0     25 0.282  0.0575 0.17   0.277 0.403
#> 6 South Africa  ZAF                26           0     18 0.752  0.0217 0.712  0.750 0.779
```

Missing years are counted against the years V-Dem covers each country.
For a formatted table, pass the result to `gt::gt()` or
`DT::datatable()`.

## V-Dem versions and downloaded files

[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/reference/fetchdem.md)
uses the latest V-Dem version unless you give another one, such as
`version = "v16"`. Naming the version in your code means it gives the
same data after V-Dem’s next release.

Each indicator is downloaded once and kept in a folder on your computer,
so fetching it again is fast and works offline.
[`cleardem()`](https://eteitelbaum.github.io/vdemlite/reference/cleardem.md)
deletes the downloaded files, all of them or one version’s.

The data come from an [unofficial mirror of the V-Dem dataset on Hugging
Face](https://huggingface.co/datasets/eteitelbaum/vdem-parquet). Hugging
Face allows 3,000 downloads per 5 minutes from one internet address
without an account, which a whole class on one network can reach.
`vdemlite` then waits and tries again; to avoid the wait, set a free
[Hugging Face access token](https://huggingface.co/settings/tokens) as
`HF_TOKEN` in your `.Renviron` file.

## Citing V-Dem

Cite V-Dem when you use the data: the dataset (Coppedge et al. 2026,
<https://doi.org/10.23696/vdemds26> for v16) and the measurement model
(Pemstein et al. 2026). `citation("vdemlite")` gives both, and a
citation for the package itself; `toBibtex(citation("vdemlite"))` gives
them as BibTeX. V-Dem’s full list of suggested citations comes with its
[dataset download](https://www.v-dem.net/data/the-v-dem-dataset/).
