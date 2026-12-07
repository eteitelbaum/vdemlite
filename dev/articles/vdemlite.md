# Get started with vdemlite

`vdemlite` gets data from the [Varieties of Democracy
(V-Dem)](https://www.v-dem.net/data/the-v-dem-dataset/) Country-Year
dataset one indicator at a time. This article shows how to find
indicators and fetch them for the countries and years you need. It also
illustrates how to use the arguments for V-Dem’s uncertainty estimates
and coder counts, and how to summarize V-Dem indicators.

``` r

library(vdemlite)
library(dplyr)    # for summarizing by region below
library(ggplot2)  # for the plots below
```

`vdemlite` achieves this functionality through four functions:

- [`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
  fetches indicators.
- [`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md)
  finds indicators by tag, name or description, and shows what a group
  of indicators holds.
- [`summarizedem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/summarizedem.md)
  summarizes one indicator by country.
- [`cleardem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/cleardem.md)
  deletes the files `vdemlite` has downloaded.

## Fetching data

Give
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
one or more V-Dem tags. Without years or countries, you get every
country and every year with data:

``` r

polyarchy <- fetchdem("v2x_polyarchy")
dim(polyarchy)
#> [1] 26954     5
range(polyarchy$year)
#> [1] 1789 2025
```

`start_year` and `end_year` filter for a range of years, while
`countries` filters for a group of countries. Countries can be names or
V-Dem’s three-letter codes (`country_text_id`, which mostly follow ISO
3166), and case doesn’t matter:

``` r

fetchdem(c("v2x_polyarchy", "v2xel_frefair"),
         start_year = 2020, countries = c("USA", "Sweden"))
#> # A tibble: 12 × 6
#>    country_name             country_text_id country_id  year v2x_polyarchy v2xel_frefair
#>    <chr>                    <chr>                <int> <int>         <dbl>         <dbl>
#>  1 Sweden                   SWE                      5  2020         0.901         0.947
#>  2 Sweden                   SWE                      5  2021         0.9           0.947
#>  3 Sweden                   SWE                      5  2022         0.892         0.946
#>  4 Sweden                   SWE                      5  2023         0.883         0.945
#>  5 Sweden                   SWE                      5  2024         0.881         0.945
#>  6 Sweden                   SWE                      5  2025         0.889         0.945
#>  7 United States of America USA                     20  2020         0.815         0.855
#>  8 United States of America USA                     20  2021         0.821         0.827
#>  9 United States of America USA                     20  2022         0.833         0.837
#> 10 United States of America USA                     20  2023         0.857         0.905
#> 11 United States of America USA                     20  2024         0.843         0.9  
#> 12 United States of America USA                     20  2025         0.735         0.902
```

The result has one row per country-year and one column per indicator.
With `wide = FALSE` it returns the data in long form, which suits
plotting several indicators at once:

``` r

fetchdem(c("v2x_polyarchy", "v2xel_frefair"),
         start_year = 2024, countries = c("USA", "SWE"), wide = FALSE)
#> # A tibble: 8 × 6
#>   country_name             country_text_id country_id  year indicator     value
#>   <chr>                    <chr>                <int> <int> <chr>         <dbl>
#> 1 Sweden                   SWE                      5  2024 v2x_polyarchy 0.881
#> 2 Sweden                   SWE                      5  2024 v2xel_frefair 0.945
#> 3 Sweden                   SWE                      5  2025 v2x_polyarchy 0.889
#> 4 Sweden                   SWE                      5  2025 v2xel_frefair 0.945
#> 5 United States of America USA                     20  2024 v2x_polyarchy 0.843
#> 6 United States of America USA                     20  2024 v2xel_frefair 0.9  
#> 7 United States of America USA                     20  2025 v2x_polyarchy 0.735
#> 8 United States of America USA                     20  2025 v2xel_frefair 0.902
```

A country-year appears only if it has a value for at least one of the
indicators you asked for.

To give a column a shorter name, you can rename the indicator. Its
uncertainty columns (below) take the new name too:

``` r

fetchdem(c(polyarchy = "v2x_polyarchy", libdem = "v2x_libdem"),
         start_year = 2024, countries = c("USA", "SWE"))
#> # A tibble: 4 × 6
#>   country_name             country_text_id country_id  year polyarchy libdem
#>   <chr>                    <chr>                <int> <int>     <dbl>  <dbl>
#> 1 Sweden                   SWE                      5  2024     0.881  0.846
#> 2 Sweden                   SWE                      5  2025     0.889  0.853
#> 3 United States of America USA                     20  2024     0.843  0.751
#> 4 United States of America USA                     20  2025     0.735  0.571
```

A tag that doesn’t exist is an error, with suggestions:

``` r

fetchdem("v2x_polyarcy")
#> Error:
#> ! Not in V-Dem v16: "v2x_polyarcy".
#> For "v2x_polyarcy", did you mean "v2x_polyarchy" or "v2x_polyarchy_all" or "e_v2x_polyarchy_3C"?
#> Find tags and groups with searchdem().
```

## Countries and regions

[`country_search()`](https://eteitelbaum.github.io/vdemlite/dev/reference/country_search.md)
lists V-Dem’s countries with their codes, regions and the years they
cover. Give it part of a name to search:

``` r

country_search("korea")
#> # A tibble: 2 × 6
#>   country_name country_text_id country_id region         first_year last_year
#>   <chr>        <chr>                <int> <fct>               <int>     <int>
#> 1 North Korea  PRK                     41 Asia & Pacific       1945      2025
#> 2 South Korea  KOR                     42 Asia & Pacific       1789      2025
```

V-Dem includes historical states and territories, such as the German
Democratic Republic and Zanzibar, so some countries cover only part of
the period.

The `countries` argument also accepts V-Dem’s six regions, which select
all the countries in them: Eastern Europe and Central Asia, Latin
America and the Caribbean, The Middle East and North Africa, Sub-Saharan
Africa, Western Europe and North America, and Asia and Pacific. For
example, `countries = "Sub-Saharan Africa"`.

`region = TRUE` adds each country’s region as a column, ready for
grouping or coloring a plot. The column uses short labels that fit in a
legend, such as “E. Europe & C. Asia” and “MENA” (see
[`?fetchdem`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
for the full list):

``` r

dem <- fetchdem("v2x_polyarchy", start_year = 2025, region = TRUE)
dem |>
  group_by(region) |>
  summarize(polyarchy = mean(v2x_polyarchy))
#> # A tibble: 6 × 2
#>   region                 polyarchy
#>   <fct>                      <dbl>
#> 1 E. Europe & C. Asia        0.502
#> 2 Latin America              0.600
#> 3 MENA                       0.225
#> 4 Sub-Saharan Africa         0.383
#> 5 W. Europe & N. America     0.832
#> 6 Asia & Pacific             0.434
```

The `region` column is a factor, so tables and plots list the regions in
V-Dem’s order rather than alphabetically.

To add data from other sources, such as GDP or population, see [Joining
other
data](https://eteitelbaum.github.io/vdemlite/dev/articles/joining-data.md).

## Finding indicators

[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md)
searches the tags, names and descriptions of all indicators, ignoring
case:

``` r

searchdem("judicial")
#> # A tibble: 10 × 11
#>    tag      name  description section forms group scale_min scale_max first_year last_year countries
#>    <chr>    <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>     <int>     <int>
#>  1 v2clkill Free… How far pe… Civil … osp,… NA           NA        NA       1789      2025       201
#>  2 v2juacc… Judi… How often … The ju… osp,… NA           NA        NA       1789      2025       200
#>  3 v2jucor… Judi… How often … The ju… osp,… NA           NA        NA       1789      2025       200
#>  4 v2jupur… Judi… Whether ju… The ju… osp,… NA           NA        NA       1900      2025       183
#>  5 v2juref… Judi… Whether fo… The ju… osp,… NA           NA        NA       1900      2025       183
#>  6 v2jurev… Judi… Whether an… The ju… osp,… NA           NA        NA       1789      2025       200
#>  7 v2x_corr Poli… Overall po… Indices 3C, … v2x_…         0         1       1789      2025       200
#>  8 v2x_juc… Judi… Index of h… Indices 3C, … v2x_…         0         1       1789      2025       200
#>  9 v2x_lib… Libe… Index of l… Indices 3C, … v2x_…         0         1       1789      2025       200
#> 10 v2x_lib… Libe… Index of h… Indices 3C, … v2x_…         0         1       1789      2025       200
```

Because it searches the descriptions too, you can search for a concept
that isn’t in V-Dem’s name for a variable. For example, none of these
variables has “protest” in its name:

``` r

searchdem("protest")
#> # A tibble: 10 × 11
#>    tag      name  description section forms group scale_min scale_max first_year last_year countries
#>    <chr>    <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>     <int>     <int>
#>  1 v2caass… Free… How far au… Civic … osp,… NA           NA        NA       1900      2025       180
#>  2 v2caaut… Mobi… How often … Civic … osp,… NA           NA        NA       1900      2025       180
#>  3 v2cacon… Mass… Whether pr… Civic … osp,… NA           NA        NA       1900      2025       180
#>  4 v2cadem… Mobi… How often … Civic … osp,… NA           NA        NA       1900      2025       180
#>  5 v2cagen… Mass… How often … Civic … osp,… NA           NA        NA       1900      2025       180
#>  6 v2casoe  Stat… Whether a … Civic … 7 op… NA            0         1       1900      2025       180
#>  7 v2edpol… Poli… How much s… Indoct… osp,… NA           NA        NA       1945      2021       160
#>  8 v2smorg… Aver… How often … Digita… osp,… NA           NA        NA       2000      2025       179
#>  9 v2smorg… Elit… How freque… Digita… osp,… NA           NA        NA       2000      2025       179
#> 10 v2smorg… Type… Which kind… Digita… 10 o… NA            0         1       2000      2025       179
```

Printed tables cut the descriptions short. To read them in full, pull
them out:

``` r

searchdem("protest") |> pull(description)
#>  [1] "How far authorities allow and protect peaceful public gatherings and protests in practice, rather than banning or violently suppressing them; higher means greater respect."       
#>  [2] "How often and how large mass protests, rallies or strikes supporting autocratic rulers or undermining democratic institutions were in a year; higher means more and bigger events."
#>  [3] "Whether protests, strikes and rallies occurred mainly in the capital or across other cities; higher means events were less concentrated in the capital."                           
#>  [4] "How often and how large mass protests, strikes or sit-ins supporting democratic institutions and civil liberties were in a year; higher means more frequent, larger events."       
#>  [5] "How often and how large mass protests, strikes, sit-ins and state-organized rallies were in a year; higher means more frequent, larger mobilization."                              
#>  [6] "Whether a national state of emergency or martial law was in force during the year, and its cause: disaster, terrorism, war, protest or other."                                     
#>  [7] "How much school political-education subjects teach citizens' political rights and duties, such as voting, protest, unions and equal protection; higher means deeper coverage."     
#>  [8] "How often ordinary citizens rely on social media platforms to coordinate protests, rallies or other in-person political activity; higher means more frequent use."                 
#>  [9] "How frequently domestic political elites rely on social media platforms to mobilize real-world political activity like protests or rallies; higher means more frequent use."       
#> [10] "Which kinds of real-world political activity, such as protests, strikes, voting, riots or violence, people most often organize through social media."
```

The search can be a regular expression, such as `"corrupt|bribe"`. Each
row is one variable, with:

- `description`: a sentence on what it measures and which way is higher.
  The descriptions were drafted with an AI model (Claude) based on the
  V-Dem Codebook and checked against the original codebook entry by a
  second model and by hand ([how they were
  made](https://github.com/eteitelbaum/vdemlite/blob/main/data-raw/descriptions/README.md)).
  See the [codebook](https://www.v-dem.net/data/the-v-dem-dataset/) for
  the exact question wording and response scale;
- `section`: the section of the V-Dem Codebook it’s listed in, such as
  “The media”: filter on it to browse a topic;
- `forms`: its other forms (see below);
- `group`: for an index, the group that fetches it together with all its
  components;
- `scale_min` and `scale_max`: the lowest and highest values its scale
  allows (0 and 1 for most indices; blank where there’s no fixed range,
  as for the main tag of an expert-coded variable: see below);
- `first_year`, `last_year` and `countries`: its coverage.

[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md)
with no search lists every variable. To browse them in a table with a
search box, use `View(searchdem())` in RStudio or Positron, or the
[DT](https://rstudio.github.io/DT/) package, which also works in Quarto
and R Markdown documents. Here is every variable, made with DT:

``` r

searchdem() |>
  select(tag, name, description) |>
  DT::datatable(rownames = FALSE)
```

## Groups of indicators

Groups fetch several indicators at once. They follow V-Dem’s structure
of indices, from each version’s *Structure of Aggregation* document:

| Group | What it holds |
|----|----|
| `"high_level"` | The five high-level democracy indices: electoral, liberal, participatory, deliberative and egalitarian |
| `"mid_level"`, `"lower_level"`, `"indicator"` | Every index or indicator at that level of the democracy indices |
| `"other_indices"` | V-Dem’s other indices, such as accountability, corruption and Regimes of the World |
| `"v2x_libdem_all"`, and one for every index | The index and every index and indicator that goes into it |
| `"civic_space"`, `"academic_space"`, … | Topics |

The levels are V-Dem’s terms for the democracy indices and what goes
into them; V-Dem’s other indices have no levels.

The
[Groups](https://eteitelbaum.github.io/vdemlite/dev/reference/indicator_groups.md)
page lists all of them. Give a group to
[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md)
to see what it holds:

``` r

searchdem("v2x_liberal_all")
#> # A tibble: 32 × 11
#>    tag      name  description section forms group scale_min scale_max first_year last_year countries
#>    <chr>    <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>     <int>     <int>
#>  1 v2clacj… Acce… How well m… Civil … osp,… NA           NA        NA       1789      2025       200
#>  2 v2clacj… Acce… How well w… Civil … osp,… NA           NA        NA       1789      2025       200
#>  3 v2cldmo… Free… How freely… Civil … osp,… NA           NA        NA       1789      2025       201
#>  4 v2cldmo… Free… How freely… Civil … osp,… NA           NA        NA       1789      2025       201
#>  5 v2clfmo… Free… How freely… Civil … osp,… NA           NA        NA       1789      2025       201
#>  6 v2clkill Free… How far pe… Civil … osp,… NA           NA        NA       1789      2025       201
#>  7 v2clprp… Prop… How widely… Civil … osp,… NA           NA        NA       1789      2025       200
#>  8 v2clprp… Prop… How widely… Civil … osp,… NA           NA        NA       1789      2025       200
#>  9 v2clrel… Free… How freely… Civil … osp,… NA           NA        NA       1789      2025       201
#> 10 v2clrsp… Rigo… Whether ci… Civil … osp,… NA           NA        NA       1789      2025       200
#> # ℹ 22 more rows
```

This group holds the liberal component index, the three indices it is
built from (equality before the law, judicial constraints on the
executive, legislative constraints on the executive), the indices below
those, and all their indicators (32 in all). To fetch them for India
since 2000:

``` r

liberal_ind <- fetchdem("v2x_liberal_all", countries = "IND", start_year = 2000)
dim(liberal_ind)
#> [1] 26 36
```

You can mix groups and tags: `fetchdem(c("high_level", "v2x_corr"))`.

## Forms of a variable

Most of V-Dem’s variables are coded by experts, and each comes in
several forms, each with its own tag:

| Tag | Form |
|----|----|
| `v2elfrfair` | The measurement model’s estimate, on a continuous scale centered on 0. This is the one to use for most analyses |
| `v2elfrfair_osp` | The estimate converted back to the original response scale (0–4 here) |
| `v2elfrfair_ord` | The most likely answer category |
| `v2elfrfair_mean` | The plain average of the coders’ answers |

V-Dem’s indices also come as categories: `e_v2x_polyarchy_3C`, `_4C` and
`_5C`.
[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md)
lists every form, each with its range, with `forms = TRUE`. The model’s
estimate has no fixed range; the other forms run from 0 to the top
answer category:

``` r

searchdem("v2elfrfair", forms = TRUE)
#> # A tibble: 4 × 11
#>   tag       name  description section form  group scale_min scale_max first_year last_year countries
#>   <chr>     <chr> <chr>       <chr>   <chr> <chr>     <dbl>     <dbl>      <int>     <int>     <int>
#> 1 v2elfrfa… Elec… Overall as… Electi… main  NA           NA        NA       1789      2025       198
#> 2 v2elfrfa… Elec… Overall as… Electi… mean  NA            0         4       1789      2025       198
#> 3 v2elfrfa… Elec… Overall as… Electi… ord   NA            0         4       1789      2025       198
#> 4 v2elfrfa… Elec… Overall as… Electi… osp   NA            0         4       1789      2025       198
```

Questions where coders could pick several answers (“choose all that
apply”) have one indicator per answer. Their question name fetches all
of them: `fetchdem("v2elsnlfc")` gives `v2elsnlfc_0` (rural areas) to
`v2elsnlfc_21`.

## Each country’s most recent values

`latest = 1` keeps each country’s most recent year with a value, for
each indicator. Countries’ data end in different years, and some
countries no longer exist. You can set a `start_year` as well to avoid
getting values from the distant past:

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

You can vary the value of `latest` to keep more than one recent value.
For example, `latest = 3` keeps the three most recent years.

## Uncertainty

V-Dem estimates its expert-coded variables and indices with a
measurement model, and reports how uncertain each estimate is.
`hilo = TRUE` adds the lower and upper bounds (`_codelow`, `_codehigh`),
and `sd = TRUE` adds the standard deviation (`_sd`).

The bounds hold 68% of the estimate’s posterior distribution, about one
standard deviation each side. These are suitable for visualizations like
a line chart, where a band around each line shows approximately how sure
V-Dem is of the trend:

``` r

brics <- fetchdem("v2x_polyarchy", start_year = 2000, end_year = 2025,
                  countries = c("BRA", "RUS", "IND", "CHN", "ZAF"), hilo = TRUE)

ggplot(brics, aes(x = year, y = v2x_polyarchy, color = country_name, fill = country_name)) +
  geom_ribbon(aes(ymin = v2x_polyarchy_codelow, ymax = v2x_polyarchy_codehigh),
              alpha = 0.2, color = NA) +
  geom_line() +
  labs(title = "Democracy in the BRICS countries",
       subtitle = "With V-Dem's 68% bounds",
       x = "Year", y = "Electoral democracy index", color = "Country", fill = "Country") +
  scale_color_brewer(palette = "Dark2") +
  scale_fill_brewer(palette = "Dark2") +
  theme_minimal()
```

![](vdemlite_files/figure-html/unnamed-chunk-18-1.png)

The bands, however, are not 95% confidence intervals and may not be the
right tool for direct comparisons between countries such as “is Poland
more democratic than South Africa?” For such comparisons, use the
standard deviation to build a 95% interval instead:

``` r

dem <- fetchdem("v2x_libdem", start_year = 2025, sd = TRUE,
                countries = c("USA", "HUN", "IND", "BRA", "ZAF", "POL", "TUR", "MEX"))
dem$lower <- dem$v2x_libdem - 1.96 * dem$v2x_libdem_sd
dem$upper <- dem$v2x_libdem + 1.96 * dem$v2x_libdem_sd

ggplot(dem, aes(x = v2x_libdem, xmin = lower, xmax = upper,
                y = reorder(country_name, v2x_libdem))) +
  geom_pointrange() +
  labs(title = "Liberal democracy index, 2025",
       subtitle = "With 95% intervals (estimate ± 1.96 SD)",
       x = "Liberal democracy index", y = NULL) +
  theme_minimal()
```

![](vdemlite_files/figure-html/unnamed-chunk-19-1.png)

Note that the ± 1.96 SD interval assumes the posterior is roughly
normal, and for an index near 0 or 1 it can run past the end of the
scale.

## Number of coders

For expert-coded variables, `min_coders` keeps only values from at least
that many coders. The V-Dem codebook advises against estimates from 3 or
fewer coders and recommends 5 or more. That advice applies mainly to the
contemporary data, where most values have 5 or more coders. Before 1900,
most values come from a single coder, so a threshold of 4 or 5 drops all
of them:

``` r

all_years <- fetchdem("v2elfrfair")
enough <- fetchdem("v2elfrfair", min_coders = 5)
c(all = nrow(all_years), five_or_more = nrow(enough))
#>          all five_or_more 
#>        15982        10645
sum(enough$year < 1900)  # values left from before 1900
#> [1] 0
```

Election variables are coded in election years, and V-Dem repeats the
value in the years until the next election. Those years are judged by
the number of coders of the most recent election that the value comes
from. Indices have no coder count, so `min_coders` leaves them as they
are.

## Summarizing an indicator

[`summarizedem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/summarizedem.md)
gives, for each country and for all the countries together, how many
years have a value, the share missing, and the mean, standard deviation,
minimum, median and maximum:

``` r

summarizedem("v2x_polyarchy", start_year = 2000,
             countries = c("BRA", "RUS", "IND", "CHN", "ZAF"))
#> Electoral democracy index (v2x_polyarchy), 2000-2025, 5 countries
#> # A tibble: 6 × 10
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
[`DT::datatable()`](https://rdrr.io/pkg/DT/man/datatable.html).

## V-Dem versions and downloaded files

[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
uses the latest V-Dem version unless you give another one with
`version`. Three versions are currently available: `"v14"`, `"v15"` and
`"v16"` (V-Dem’s March 2024, 2025 and 2026 releases). Naming the version
in your code means it gives the same data after V-Dem’s next release.

Each indicator is downloaded once and kept in a folder on your computer,
so fetching it again is fast and works offline.
[`cleardem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/cleardem.md)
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
