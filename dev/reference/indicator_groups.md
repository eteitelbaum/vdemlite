# Groups of V-Dem indicators

Names you can give
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
(and
[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md))
in place of indicator tags, to get a set of indicators at once. They
follow V-Dem's structure of indices, from each version's *Structure of
Aggregation* document;
[`searchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/searchdem.md)
shows each index's group in its `group` column. Topics can also be
written with spaces (`"civic space"`).

## Details

The levels are V-Dem's terms for the five democracy indices and what
goes into them. V-Dem's other indices (accountability, corruption,
Regimes of the World and so on) have no levels: they're in
`other_indices`. Each index's `_all` group holds the index and
everything that goes into it, down to the indicators. Two kinds of index
come without their components when another index includes them, since
each has its own group: the five democracy indices (`v2x_libdem_all`
includes `v2x_polyarchy`, not its components) and the electoral regime
index (`v2x_elecreg`).

This list is for V-Dem v16. Each version's groups follow that version's
document, so older versions lack some groups and some groups hold fewer
indicators; `searchdem(group, version = "v14")` shows a group in any
version. "Indicators" is the number of columns
[`fetchdem()`](https://eteitelbaum.github.io/vdemlite/dev/reference/fetchdem.md)
returns (each option of a multiple-selection question counts).

## Levels

|  |  |  |
|----|----|----|
| Group | Contents | Indicators |
| `high_level` | The five democracy indices: electoral, liberal, participatory, deliberative and egalitarian | 5 |
| `mid_level` | Their components, such as the liberal component index | 6 |
| `lower_level` | The indices that go into those, such as the clean elections index | 22 |
| `indicator` | The indicators that go into the democracy indices | 114 |

## Other indices

|  |  |  |
|----|----|----|
| Group | Contents | Indicators |
| `other_indices` | V-Dem's other indices (its "Indices Created Using V-Dem Data"), such as accountability, corruption and Regimes of the World | 72 |

## Topics

|  |  |  |
|----|----|----|
| Group | Contents | Indicators |
| `academic_space` | Topic: academic space | 9 |
| `citizen_engagement` | Topic: citizen engagement | 4 |
| `civic_space` | Topic: civic space | 10 |
| `indoctrination` | V-Dem's indoctrination indices and the questions they're built from | 38 |
| `legitimation` | Topic: legitimation | 9 |
| `mass_mobilization` | Topic: mass mobilization | 4 |

## Democracy indices and their components

|  |  |  |
|----|----|----|
| Group | Contents | Indicators |
| `v2x_delibdem_all` | Deliberative democracy index and its components | 8 |
| `v2x_egaldem_all` | Egalitarian democracy index and its components | 16 |
| `v2x_libdem_all` | Liberal democracy index and its components | 34 |
| `v2x_partipdem_all` | Participatory democracy index and its components | 50 |
| `v2x_polyarchy_all` | Electoral democracy index and its components | 54 |

## Mid-level indices and their components

|  |  |  |
|----|----|----|
| Group | Contents | Indicators |
| `v2x_egal_all` | Egalitarian component index and its components | 14 |
| `v2x_liberal_all` | Liberal component index and its components | 32 |
| `v2x_partip_all` | Participatory component index and its components | 48 |
| `v2xdl_delib_all` | Deliberative component index and its components | 6 |

## Lower-level indices and their components

|  |  |  |
|----|----|----|
| Group | Contents | Indicators |
| `v2x_cspart_all` | Civil society participation index and its components | 5 |
| `v2x_elecoff_all` | Elected officials index and its components | 21 |
| `v2x_elecreg_all` | Electoral regime index and its components | 20 |
| `v2x_frassoc_thick_all` | Freedom of association thick index and its components | 8 |
| `v2x_freexp_altinf_all` | Freedom of Expression and Alternative Sources of Information index and its components | 11 |
| `v2x_jucon_all` | Judicial constraints on the executive index and its components | 6 |
| `v2x_suffr_all` | Share of population with suffrage and its components | 2 |
| `v2xcl_acjst_all` | Access to justice and its components | 3 |
| `v2xcl_disc_all` | Freedom of discussion and its components | 3 |
| `v2xcl_dmove_all` | Freedom of domestic movement and its components | 3 |
| `v2xcl_prpty_all` | Property rights and its components | 3 |
| `v2xcl_rol_all` | Equality before the law and individual liberty index and its components | 19 |
| `v2xcl_slave_all` | Freedom from forced labor and its components | 3 |
| `v2xdd_dd_all` | Direct popular vote index and its components | 34 |
| `v2xeg_eqaccess_all` | Equal access index and its components | 4 |
| `v2xeg_eqdr_all` | Equal distribution of resources index and its components | 5 |
| `v2xeg_eqprotec_all` | Equal protection index and its components | 4 |
| `v2xel_frefair_all` | Clean elections index and its components | 10 |
| `v2xel_locelec_all` | Local government index and its components | 4 |
| `v2xel_regelec_all` | Regional government index and its components | 4 |
| `v2xex_elecleg_all` | Legislature directly elected and its components | 7 |
| `v2xlg_legcon_all` | Legislative constraints on the executive index and its components | 5 |

## Other indices and their components

|  |  |  |
|----|----|----|
| Group | Contents | Indicators |
| `v2x_accountability_all` | Accountability index and its components | 50 |
| `v2x_civlib_all` | Civil liberties index and its components | 30 |
| `v2x_clphy_all` | Physical violence index and its components | 3 |
| `v2x_clpol_all` | Political civil liberties index and its components | 13 |
| `v2x_clpriv_all` | Private civil liberties index and its components | 13 |
| `v2x_corr_all` | Political corruption index and its components | 9 |
| `v2x_delibdem_stock_all` | Deliberative Democracy Stock and its components | 2 |
| `v2x_diagacc_all` | Diagonal accountability index and its components | 15 |
| `v2x_divparctrl_all` | Divided party control index and its components | 3 |
| `v2x_EDcomp_thick_all` | Electoral component index and its components | 41 |
| `v2x_egaldem_stock_all` | Egalitarian Democracy Stock and its components | 2 |
| `v2x_electoral_integrity_all` | Electoral Integrity Index and its components | 57 |
| `v2x_ex_confidence_all` | Confidence dimension index and its components | 9 |
| `v2x_ex_direlect_all` | Direct election dimension index and its components | 9 |
| `v2x_ex_hereditary_all` | Hereditary dimension index and its components | 9 |
| `v2x_ex_military_all` | Military dimension index and its components | 16 |
| `v2x_ex_party_all` | Ruling party dimension index and its components | 9 |
| `v2x_execorr_all` | Executive corruption index and its components | 3 |
| `v2x_feduni_all` | Division of power index and its components | 7 |
| `v2x_freexp_all` | Freedom of expression index and its components | 8 |
| `v2x_gencl_all` | Women civil liberties index and its components | 5 |
| `v2x_gencs_all` | Women civil society participation index and its components | 4 |
| `v2x_gender_all` | Women political empowerment index and its components | 14 |
| `v2x_genpp_all` | Women political participation index and its components | 4 |
| `v2x_horacc_all` | Horizontal accountability index and its components | 10 |
| `v2x_hosabort_all` | Presidential election aborted and its components | 6 |
| `v2x_hosinter_all` | Chief executive no longer elected and its components | 4 |
| `v2x_legabort_all` | Legislative or constituent assembly election aborted and its components | 7 |
| `v2x_libdem_stock_all` | Liberal Democracy Stock and its components | 2 |
| `v2x_neopat_all` | Neopatrimonial Rule Index and its components | 17 |
| `v2x_partipdem_stock_all` | Participatory Democracy Stock and its components | 2 |
| `v2x_polyarchy_stock_all` | Electoral Democracy Stock and its components | 2 |
| `v2x_pubcorr_all` | Public sector corruption index and its components | 3 |
| `v2x_regime_all` | Regimes of the world – the RoW measure and its components | 73 |
| `v2x_rule_all` | Rule of law index and its components | 17 |
| `v2x_veracc_all` | Vertical accountability index and its components | 19 |
| `v2xca_academ_all` | Academic Freedom Index and its components | 6 |
| `v2xcs_ccsi_all` | Core civil society index and its components | 4 |
| `v2xdd_cic_all` | Citizen-initiated component of direct popular vote index and its components | 22 |
| `v2xdd_i_ci_all` | Popular initiative index and its components | 11 |
| `v2xdd_i_or_all` | Obligatory referendum index and its components | 7 |
| `v2xdd_i_pl_all` | Plebiscite index and its components | 8 |
| `v2xdd_i_rf_all` | Popular referendum index and its components | 10 |
| `v2xdd_toc_all` | Top-Down component of direct popular vote index and its components | 16 |
| `v2xed_ed_cent_all` | Centralization of the education system and its components | 3 |
| `v2xed_ed_con_all` | Indoctrination content in education and its components | 7 |
| `v2xed_ed_ctag_all` | Control over educational agents and its components | 5 |
| `v2xed_ed_dmcon_all` | Democratic indoctrination content in education and its components | 5 |
| `v2xed_ed_inco_all` | Indoctrination coherence in education and its components | 9 |
| `v2xed_ed_inpt_all` | Indoctrination potential in education and its components | 14 |
| `v2xed_ed_poed_all` | Political education effort in education and its components | 4 |
| `v2xed_ed_ptcon_all` | Patriotic indoctrination content in education and its components | 3 |
| `v2xed_ptcon_all` | Patriotic indoctrination content in education and the media and its components | 4 |
| `v2xedvd_inpt_all` | Indoctrination potential in education and the media and its components | 26 |
| `v2xedvd_me_cent_all` | Centralization of media control and its components | 5 |
| `v2xedvd_me_ctag_all` | Control over media agents and its components | 6 |
| `v2xedvd_me_inco_all` | Indoctrination coherence (potential) in the media and its components | 12 |
| `v2xel_elecparl_all` | Legislative or constituent assembly election and its components | 5 |
| `v2xel_elecpres_all` | Presidential election and its components | 3 |
| `v2xex_elecreg_all` | Executive electoral regime index and its components | 11 |
| `v2xlg_elecreg_all` | Legislative electoral regime index and its components | 10 |
| `v2xlg_leginter_all` | Legislature closed down or aborted and its components | 3 |
| `v2xme_altinf_all` | Alternative sources of information index and its components | 4 |
| `v2xnp_client_all` | Clientelism Index and its components | 5 |
| `v2xnp_pres_all` | Presidentialism Index and its components | 10 |
| `v2xnp_regcorr_all` | Regime corruption and its components | 5 |
| `v2xpe_exlecon_all` | Exclusion by Socio-Economic Group and its components | 5 |
| `v2xpe_exlgender_all` | Exclusion by Gender index and its components | 6 |
| `v2xpe_exlgeo_all` | Exclusion by Urban-Rural Location index and its components | 6 |
| `v2xpe_exlpol_all` | Exclusion by Political Group index and its components | 5 |
| `v2xpe_exlsocgr_all` | Exclusion by Social Group index and its components | 6 |
| `v2xps_party_all` | Party institutionalization index and its components | 7 |

## Examples

``` r
fetchdem("high_level", start_year = 2000)
#> # A tibble: 4,636 × 9
#>    country_name country_text_id country_id  year v2x_delibdem v2x_egaldem
#>    <chr>        <chr>                <int> <int>        <dbl>       <dbl>
#>  1 Mexico       MEX                      3  2000        0.477       0.344
#>  2 Mexico       MEX                      3  2001        0.542       0.344
#>  3 Mexico       MEX                      3  2002        0.552       0.35 
#>  4 Mexico       MEX                      3  2003        0.559       0.359
#>  5 Mexico       MEX                      3  2004        0.567       0.365
#>  6 Mexico       MEX                      3  2005        0.575       0.365
#>  7 Mexico       MEX                      3  2006        0.542       0.346
#>  8 Mexico       MEX                      3  2007        0.526       0.326
#>  9 Mexico       MEX                      3  2008        0.535       0.331
#> 10 Mexico       MEX                      3  2009        0.534       0.331
#> # ℹ 4,626 more rows
#> # ℹ 3 more variables: v2x_libdem <dbl>, v2x_partipdem <dbl>,
#> #   v2x_polyarchy <dbl>
searchdem("v2x_civlib_all")   # what a group holds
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
```
