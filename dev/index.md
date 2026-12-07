# vdemlite

`vdemlite` gets data from the [Varieties of Democracy
(V-Dem)](https://www.v-dem.net/data/the-v-dem-dataset/) Country-Year
dataset one indicator at a time, so you don’t have to download and load
the whole dataset in order to use a few of them.

It covers all of V-Dem’s own indicators (1,909 in version 16), for every
country and year from 1789 on, including uncertainty estimates and coder
counts. It downloads only the indicators you ask for, making it light
enough for cloud and production environments.

`vdemlite` also incorporates additional functionality that makes it
easier to work with the data. You can specify countries (by name, code
or region) and years, rename indicators, get data in wide or long
format, request uncertainty bounds, fetch groups of related indicators,
and choose among V-Dem’s releases. It also includes functions to search
for indicators and countries and to summarize indicators.

## Installation

Install the development version from
[GitHub](https://github.com/eteitelbaum/vdemlite):

``` r

# install.packages("pak")
pak::pak("eteitelbaum/vdemlite")
```

## Fetch data

[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
takes V-Dem tags, and optionally years and countries. Here is the
electoral democracy index (`v2x_polyarchy`) for the BRICS countries:

``` r

library(vdemlite)

brics <- fetchdem("v2x_polyarchy",
                  start_year = 2000, end_year = 2025,
                  countries = c("BRA", "RUS", "IND", "CHN", "ZAF"))
head(brics)
#>   country_name country_text_id country_id year v2x_polyarchy
#> 1 South Africa             ZAF          8 2000         0.743
#> 2 South Africa             ZAF          8 2001         0.743
#> 3 South Africa             ZAF          8 2002         0.743
#> 4 South Africa             ZAF          8 2003         0.743
#> 5 South Africa             ZAF          8 2004         0.764
#> 6 South Africa             ZAF          8 2005         0.778
```

The result is a data frame with one row per country-year and one column
per indicator, ready for plotting or analysis:

``` r

library(ggplot2)

ggplot(brics, aes(x = year, y = v2x_polyarchy, color = country_name)) +
  geom_line() +
  labs(title = "Democracy in the BRICS countries",
       x = "Year", y = "Electoral democracy index", color = "Country") +
  scale_color_brewer(palette = "Dark2") +
  theme_minimal()
```

![](reference/figures/README-brics-plot-1.png)

To get the data in long form (one row per country, year, and indicator),
specify `wide = FALSE`.

Leaving out `start_year` and `end_year` returns all years, and leaving
out `countries` returns all countries.

## Find indicators

[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md)
searches indicator tags, names and descriptions, so you can search for a
concept even when it isn’t in V-Dem’s name for a variable:

``` r

searchdem("protest")
#> # A tibble: 10 × 11
#>    tag      name  description section forms group scale_min scale_max first_year last_year countries
#>    <chr>    <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>     <int>     <int>
#>  1 v2caass… Free… How far au… Civic … osp,… <NA>         NA        NA       1900      2025       180
#>  2 v2caaut… Mobi… How often … Civic … osp,… <NA>         NA        NA       1900      2025       180
#>  3 v2cacon… Mass… Whether pr… Civic … osp,… <NA>         NA        NA       1900      2025       180
#>  4 v2cadem… Mobi… How often … Civic … osp,… <NA>         NA        NA       1900      2025       180
#>  5 v2cagen… Mass… How often … Civic … osp,… <NA>         NA        NA       1900      2025       180
#>  6 v2casoe  Stat… Whether a … Civic … 7 op… <NA>          0         1       1900      2025       180
#>  7 v2edpol… Poli… How much s… Indoct… osp,… <NA>         NA        NA       1945      2021       160
#>  8 v2smorg… Aver… How often … Digita… osp,… <NA>         NA        NA       2000      2025       179
#>  9 v2smorg… Elit… How freque… Digita… osp,… <NA>         NA        NA       2000      2025       179
#> 10 v2smorg… Type… Which kind… Digita… 10 o… <NA>          0         1       2000      2025       179
```

Each row returned represents one variable. `description` says in a
sentence what it measures and which way is higher. The descriptions were
drafted with an AI model (Claude) and checked against the V-Dem Codebook
by a second model and by hand ([how they were
made](https://github.com/eteitelbaum/vdemlite/blob/main/data-raw/descriptions/README.md));
the codebook has the exact question wording. `section` is the section of
the V-Dem Codebook it’s listed in (“The media”), `forms` lists its other
forms (see
[`?fetchdem`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)),
`group` names the group that fetches an index with all its components,
and `scale_min` and `scale_max` give the range its scale allows. To
fetch everything you found, pass the tags to
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md):
`fetchdem(searchdem("protest")$tag)`.

Printed tables cut the descriptions short. To read them in full, pull
them out with dplyr: `searchdem("protest") |> pull(description)`. To
browse every indicator in a table with a search box, use
`View(searchdem())` in RStudio or Positron, or
`DT::datatable(searchdem())` (needs the
[DT](https://rstudio.github.io/DT/) package), which also works in Quarto
and R Markdown documents. The [Get
started](https://eteitelbaum.github.io/vdemlite/articles/vdemlite.html)
article has a searchable table of every variable.

## Groups of indicators

The package defines groups of indicators, following V-Dem’s structure of
indices, that allow you to fetch several of them at once:

- `"high_level"`: the five high-level democracy indices (electoral,
  liberal, participatory, deliberative and egalitarian)
- `"v2x_libdem_all"`: the liberal democracy index and every index and
  indicator that goes into it (every index has a group like this)
- `"other_indices"`: V-Dem’s other indices, such as accountability,
  corruption and Regimes of the World
- `"civic_space"`: a topic

To see what a group holds, give it to
[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md):

``` r

searchdem("high_level")
#> # A tibble: 5 × 11
#>   tag       name  description section forms group scale_min scale_max first_year last_year countries
#>   <chr>     <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>     <int>     <int>
#> 1 v2x_deli… Deli… Index of h… Indices 3C, … v2x_…         0         1       1900      2025       183
#> 2 v2x_egal… Egal… Index of e… Indices 3C, … v2x_…         0         1       1900      2025       183
#> 3 v2x_libd… Libe… Index of l… Indices 3C, … v2x_…         0         1       1789      2025       200
#> 4 v2x_part… Part… Index of p… Indices 3C, … v2x_…         0         1       1789      2025       196
#> 5 v2x_poly… Elec… Overall el… Indices 3C, … v2x_…         0         1       1789      2025       202
```

All groups are listed on the
[Groups](https://eteitelbaum.github.io/vdemlite/reference/indicator_groups.html)
page.

## More options

[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
can also give you:

- **Each country’s most recent values:** `latest = 1`. Combine it with
  `start_year` to leave out countries whose data stopped long ago (such
  as East Germany).
- **Uncertainty:** `hilo = TRUE` adds V-Dem’s lower and upper bounds
  (`codelow`, `codehigh`), `sd = TRUE` the standard deviation. The
  bounds hold 68% of the estimate’s posterior, so they are **not** 95%
  confidence intervals.
- **Values from enough coders:** `min_coders = 5` keeps only values from
  at least 5 expert coders.
- **A specific V-Dem version:** `version = "v15"`. Three versions are
  currently available: `"v14"`, `"v15"` and `"v16"` (V-Dem’s 2024, 2025
  and 2026 releases). The default is the latest.

[`summarizedem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/summarizedem.md)
summarizes one indicator by country: years with data, share missing,
mean, SD and range.

``` r

summarizedem("v2x_polyarchy", start_year = 2000,
             countries = c("BRA", "RUS", "IND", "CHN", "ZAF"))
#> Electoral democracy index (v2x_polyarchy), 2000-2025, 5 countries
#> # A tibble: 6 × 10
#>   country_name  country_text_id years missing_pct unique   mean     sd   min median   max
#>   <chr>         <chr>           <int>       <dbl>  <int>  <dbl>  <dbl> <dbl>  <dbl> <dbl>
#> 1 All countries <NA>              130           0     99 0.506  0.290  0.072  0.655 0.875
#> 2 Brazil        BRA                26           0     19 0.819  0.0653 0.69   0.855 0.875
#> 3 China         CHN                26           0     16 0.0873 0.0108 0.072  0.09  0.103
#> 4 India         IND                26           0     22 0.588  0.143  0.374  0.655 0.739
#> 5 Russia        RUS                26           0     25 0.282  0.0575 0.17   0.277 0.403
#> 6 South Africa  ZAF                26           0     18 0.752  0.0217 0.712  0.750 0.779
```

## How it works

`vdemlite` downloads from an [unofficial mirror of the V-Dem dataset on
Hugging Face](https://huggingface.co/datasets/eteitelbaum/vdem-parquet),
which stores each indicator as its own small file. The values are the
same as V-Dem’s and every one is checked against V-Dem’s release when
the mirror is built. Third-party variables from V-Dem’s “Others” section
(such as Freedom House or World Bank data) aren’t included. For the
whole dataset, including those variables, use V-Dem’s
[download](https://www.v-dem.net/data/the-v-dem-dataset/) or the
[vdemdata](https://github.com/vdeminstitute/vdemdata) package. The data
keep V-Dem’s license, [CC BY-SA
4.0](https://creativecommons.org/licenses/by-sa/4.0/), while the package
code is MIT-licensed.

Downloaded files are saved in a cache folder (see
[`?cleardem`](https://eteitelbaum.github.io/vdemlite/dev/reference/cleardem.md))
and reused in later sessions, so an indicator is downloaded only once
and is available offline afterwards. Each download is checked against
the mirror’s checksums before it’s used. On servers where that folder
doesn’t last, files are downloaded again as needed.
[`cleardem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/cleardem.md)
deletes the cache.

**Classroom use:** Hugging Face allows 3,000 file downloads per 5
minutes from one internet address without an account. A class on the
same network fetching large groups of indicators could potentially reach
that limit. In such a scenario, `vdemlite` waits and tries again. If the
problem becomes acute, each user can create a free [Hugging Face account
and access token](https://huggingface.co/settings/tokens) and add it to
their `.Renviron` file as `HF_TOKEN=...` (for example with
`usethis::edit_r_environ()`).

**Apps:** in a Shiny app, downloads come from the server, so the limit
applies to its address. For a fixed set of indicators, fetch them once
when you deploy and save them with the app; otherwise, set `HF_TOKEN` on
the server.

## Citation

Please cite V-Dem when you use the data:

> Coppedge, Michael, John Gerring, Carl Henrik Knutsen, Staffan I.
> Lindberg, Jan Teorell, et al. 2026. “V-Dem
> \[Country-Year/Country-Date\] Dataset v16.” Varieties of Democracy
> (V-Dem) Project. <https://doi.org/10.23696/vdemds26>.

> Pemstein, Daniel, Kyle L. Marquardt, Eitan Tzelgov, Yi-ting Wang,
> Juraj Medzihorsky, Joshua Krusell, Farhad Miri, and Johannes von
> Römer. 2026. “The V-Dem Measurement Model: Latent Variable Analysis
> for Cross-National and Cross-Temporal Expert-Coded Data.” V-Dem
> Working Paper No. 21, 11th edition. University of Gothenburg:
> Varieties of Democracy Institute.

`citation("vdemlite")` gives these two, and a citation for the package
itself, as text or BibTeX (`toBibtex(citation("vdemlite"))`). V-Dem’s
full list of suggested citations comes with its [dataset
download](https://www.v-dem.net/data/the-v-dem-dataset/).
