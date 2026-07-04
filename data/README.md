# Data access

The survey microdata are **not redistributed** in this package, per GESIS/ISSP terms.
`code/00_build.py` regenerates `data/us_fourwave.csv` and `data/us_full23_early.csv`
locally once you have the source files below; those two CSVs, and everything
downstream that is derived at the individual-respondent level, are gitignored
rather than committed.

## ISSP National Identity module

- **ISSP 2023 — National Identity & Citizenship.** GESIS Data Archive, `ZA10010`
  v1.0.0. https://doi.org/10.4232/5.ZA10010.1.0.0
- Earlier waves (used for the 1995–2013 longitudinal comparison): ISSP 1995
  `ZA2880`, ISSP 2003 `ZA3910`, ISSP 2013 `ZA5950`. All available from the same
  archive: https://www.gesis.org/en/issp/data-and-documentation/national-identity

All four waves are free to download after a one-time GESIS registration.

## Expected layout

```
ISSP (1995-2023)/
├── ISSP 1995/National Identity I - ISSP 1995.dta
├── ISSP 2003/National Identity II - ISSP 2003.dta
├── ISSP 2013/National Identity III - ISSP 2013.dta
└── ISSP 2023/National Identity & Citizenship - ISSP 2023.dta
```

Point `code/00_build.py` at this folder with the `ISSP_DIR` environment variable
(absolute path), e.g.:

```bash
export ISSP_DIR="/path/to/ISSP (1995-2023)"
```
