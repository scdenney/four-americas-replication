# Four Americas: replication package

Data and code behind the Substack post [**"Who are the Americans?"**](https://pixelsandpatterns.substack.com/) (Pixels & Patterns), a latent-class re-run of Bonikowski & DiMaggio's (2016) "Varieties of American Popular Nationalism" typology extended across the ISSP National Identity module's four US waves (1995, 2003, 2013, 2023).

The analysis sorts Americans into four types — **Ardent, Restrictive, Creedal, Disengaged** — based on who they think counts as truly American and how proud they are of the country, and tracks how the mix of types has shifted since 1995.

## Repository layout

```
├── code/            00-06, run in order (see below)
├── data/            README.md only — microdata are not redistributed, see below
├── outputs/         aggregate-level model output (class/wave/party level, no
│                    individual respondent rows)
└── figures/         the five figures used in the post
```

## Reproduce

Requires Python (`pandas`, `numpy`, `pyreadstat`) and R (`poLCA`, `glca`, `dplyr`,
`readr`, `tidyr`, `forcats`, `ggplot2`, `ggrepel`, `scales`).

```bash
export ISSP_DIR="/path/to/ISSP (1995-2023)"   # see data/README.md
cd code
python3 00_build.py
Rscript   01_lca_replicate.R
Rscript   02_lca_temporal.R
Rscript   03_export_posteriors.R
Rscript   04_partisan_type_by_wave.R
Rscript   05_figures_map_fingerprints.R
Rscript   06_figures_time_party.R
```

Each script reads from `../data` or `../outputs` and writes back to `../outputs`
or `../figures`. `data/us_fourwave.csv`, `data/us_full23_early.csv`,
`outputs/*.rds`, and `outputs/temporal_posteriors.csv` are individual-respondent-level
files regenerated locally by the pipeline; they are gitignored, not committed.

## Data

The ISSP National Identity microdata are free but require registration and are
not redistributed here — see [`data/README.md`](data/README.md) for exactly
where to get them and how to point the code at your copy.

## Method, briefly

Latent class analysis (LCA) on 16 items asked identically across all four US
waves: 5 on who counts as "truly American" (birthplace, religion, citizenship,
feeling American, respecting institutions), 6 on national pride by domain, and
5 on national superiority. A four-class solution is selected on fit and
interpretability (`code/01_lca_replicate.R`); a multi-group model constrains
the class definitions to be identical across waves and fits better by BIC than
one that lets them drift (`code/02_lca_temporal.R`), which licenses reading
class prevalence as a trend rather than four different things being compared
across years.

Class prevalence (how many people are in each type) is survey-weighted
throughout. The class-defining item-response profiles — what each type
endorses, e.g. the fingerprint figure and the citizenship/birthplace
percentages cited in the post — come from an unweighted model fit, since
neither `poLCA` nor `glca` supports weighted estimation. A post hoc check
(re-scoring the existing classification with survey weights rather than
refitting) found this makes no material difference: every reported percentage
shifts by well under two points.

## Citation

Steven Denney, "Who are the Americans?" *Pixels & Patterns* (2026). Underlying
typology adapted from Bart Bonikowski and Paul DiMaggio, "Varieties of American
Popular Nationalism," *American Sociological Review* 81, no. 5 (2016): 949–980.

## License

Code is MIT licensed (see `LICENSE`). No data is distributed in this repository.
