#!/usr/bin/env python3
"""
00_build.py — Build analysis frames for the "Four Americas" latent-class
typology (Substack: "Who are the Americans?").

Reads the four ISSP National Identity waves (read-only; see ../data/README.md
for how to obtain them) and writes two CSVs:
  data/us_fourwave.csv     US 1995/2003/2013/2023, 16-item invariant core + covariates
  data/us_full23_early.csv US 1995/2003/2013, full 23-item B&D battery (robustness)

Indicators are kept as ORDERED CATEGORICAL integers, oriented so HIGHER = MORE
nationalist (membership/pride 1..4 with 4 = very important / very proud; hubris
1..5 with 5 = agree strongly, except "ashamed" reversed so 5 = not ashamed).

Set the ISSP_DIR environment variable to the folder holding the four wave
subdirectories (see ../data/README.md), or edit ROOT below.
"""
from pathlib import Path
import os
import numpy as np
import pandas as pd
import pyreadstat

ROOT = Path(os.environ.get("ISSP_DIR", "ISSP (1995-2023)"))
HERE = Path(__file__).resolve().parent
DATA = HERE.parent / "data"
DATA.mkdir(exist_ok=True)

# ---- the 16-item invariant core: per-wave raw variable names --------------------
# domain, item, scale, {wave: varname}
CORE = [
    ("membership", "born",         "imp4", {1995:"v15",2003:"v11",2013:"V9", 2023:"v1"}),
    ("membership", "religion",     "imp4", {1995:"v19",2003:"v15",2013:"V13",2023:"v3"}),
    ("membership", "citizenship",  "imp4", {1995:"v16",2003:"v12",2013:"V10",2023:"v2"}),
    ("membership", "feel",         "imp4", {1995:"v21",2003:"v17",2013:"V15",2023:"v5"}),
    ("membership", "respect",      "imp4", {1995:"v20",2003:"v16",2013:"V14",2023:"v4"}),
    ("pride",      "pr_arts",      "prd4", {1995:"v34",2003:"v32",2013:"V31",2023:"v18"}),
    ("pride",      "pr_democracy", "prd4", {1995:"v28",2003:"v26",2013:"V25",2023:"v14"}),
    ("pride",      "pr_economy",   "prd4", {1995:"v30",2003:"v28",2013:"V27",2023:"v16"}),
    ("pride",      "pr_history",   "prd4", {1995:"v36",2003:"v34",2013:"V33",2023:"v19"}),
    ("pride",      "pr_polinfl",   "prd4", {1995:"v29",2003:"v27",2013:"V26",2023:"v15"}),
    ("pride",      "pr_sports",    "prd4", {1995:"v33",2003:"v31",2013:"V30",2023:"v17"}),
    ("hubris",     "hu_better",    "agr5", {1995:"v25",2003:"v22",2013:"V20",2023:"v10"}),
    ("hubris",     "hu_rather",    "agr5", {1995:"v22",2003:"v19",2013:"V17",2023:"v7"}),
    ("hubris",     "hu_worldlike", "agr5", {1995:"v24",2003:"v21",2013:"V19",2023:"v9"}),
    ("hubris",     "hu_support",   "agr5", {1995:"v26",2003:"v23",2013:"V21",2023:"v11"}),
    ("hubris",     "hu_ashamed",   "agr5r",{1995:"v23",2003:"v20",2013:"V18",2023:"v8"}),
]
# 7 items that complete B&D's 23 but are ABSENT in 2023 (early-wave robustness only)
EXTRA = [
    ("identif",    "close_country","imp4", {1995:"v7", 2003:"v9", 2013:"V7"}),
    ("membership", "speak_lang",   "imp4", {1995:"v18",2003:"v14",2013:"V12"}),
    ("membership", "lived_most",   "imp4", {1995:"v17",2003:"v13",2013:"V11"}),
    ("pride",      "pr_fairtreat", "prd4", {1995:"v37",2003:"v35",2013:"V34"}),
    ("pride",      "pr_armed",     "prd4", {1995:"v35",2003:"v33",2013:"V32"}),
    ("pride",      "pr_science",   "prd4", {1995:"v32",2003:"v30",2013:"V29"}),
    ("pride",      "pr_socsec",    "prd4", {1995:"v31",2003:"v29",2013:"V28"}),
]

WAVE = {
    1995: dict(f=ROOT/"ISSP 1995"/"National Identity I - ISSP 1995.dta",
               country="v3", uscode=6, party="v292", pkind="pid", weight="v342"),
    2003: dict(f=ROOT/"ISSP 2003"/"National Identity II - ISSP 2003.dta",
               country="COUNTRY", uscode=6, party="us_prty", pkind="pid", weight="weight"),
    2013: dict(f=ROOT/"ISSP 2013"/"National Identity III - ISSP 2013.dta",
               country="V4", uscode=840, party="US_PRTY", pkind="vote", weight="WEIGHT"),
    2023: dict(f=ROOT/"ISSP 2023"/"National Identity & Citizenship - ISSP 2023.dta",
               country="country", uscode=840, party="US_PRTY", pkind="vote", weight="WEIGHT_COM"),
}

def orient(series, scale):
    """Coerce to numeric, mask invalid, orient so higher = more nationalist. Returns 1..K ints or NaN."""
    s = pd.to_numeric(series, errors="coerce")
    if scale in ("imp4", "prd4"):
        s = s.where(s.between(1, 4))
        return 5 - s                       # 4 = very important / very proud
    if scale == "agr5":
        s = s.where(s.between(1, 5))
        return 6 - s                       # 5 = agree strongly (nationalist)
    if scale == "agr5r":                    # ashamed: agree = less nationalist -> keep raw
        s = s.where(s.between(1, 5))
        return s                           # 5 = disagree strongly (not ashamed)
    raise ValueError(scale)

def code_party(series, kind):
    x = pd.to_numeric(series, errors="coerce")
    out = pd.Series(pd.NA, index=series.index, dtype="object")
    if kind == "pid":                       # 7-pt party ID: 1-3 Dem lean, 5-7 Rep lean, 4 pure indep
        out[x.isin([1, 2, 3])] = "Democrat"
        out[x.isin([5, 6, 7])] = "Republican"
        out[x.eq(4)] = "Independent"
    else:                                   # vote choice: 2 Dem, 6 Rep, other -> Other
        out[x.eq(2)] = "Democrat"
        out[x.eq(6)] = "Republican"
        out[x.isin([3, 4])] = "Other"
    return out

def find_var(meta, *keywords, exclude=()):
    """Best-effort: first variable whose label contains all keywords (and none of exclude)."""
    for name, lab in meta.column_names_to_labels.items():
        lab = (lab or "").lower()
        if all(k in lab for k in keywords) and not any(e in lab for e in exclude):
            return name
    return None

def load_us(year, items):
    m = WAVE[year]
    want = {it[3][year] for it in items if year in it[3]}
    want |= {m["country"], m["party"], m["weight"]}
    # best-effort covariates: read full metadata first to locate age/sex
    _, meta = pyreadstat.read_dta(str(m["f"]), metadataonly=True)
    age_v = find_var(meta, "age") or find_var(meta, "year of birth")
    sex_v = find_var(meta, "sex") or find_var(meta, "gender")
    for v in (age_v, sex_v):
        if v: want.add(v)
    want = [w for w in want if w in meta.column_names]
    df, _ = pyreadstat.read_dta(str(m["f"]), usecols=want)
    cc = pd.to_numeric(df[m["country"]], errors="coerce")
    us = df[cc == m["uscode"]].copy()
    out = pd.DataFrame(index=us.index)
    out["wave"] = year
    for domain, item, scale, vmap in items:
        if year in vmap and vmap[year] in us.columns:
            out[item] = orient(us[vmap[year]], scale)
        else:
            out[item] = np.nan
    out["party"] = code_party(us[m["party"]], m["pkind"])
    out["w"] = pd.to_numeric(us[m["weight"]], errors="coerce")
    if age_v and age_v in us.columns:
        age = pd.to_numeric(us[age_v], errors="coerce").where(lambda s: s.between(15, 110))
        out["age"] = age
        out["cohort"] = year - age
    else:
        out["age"] = np.nan; out["cohort"] = np.nan
    if sex_v and sex_v in us.columns:
        out["female"] = (pd.to_numeric(us[sex_v], errors="coerce") == 2).astype(float)
    else:
        out["female"] = np.nan
    return out

# ---- US four-wave core ---------------------------------------------------------
core_items = [(d, i, s, v) for (d, i, s, v) in CORE]
frames = [load_us(y, core_items) for y in (1995, 2003, 2013, 2023)]
us4 = pd.concat(frames, ignore_index=True)
core_names = [i for (_, i, _, _) in CORE]
us4.to_csv(DATA / "us_fourwave.csv", index=False)
print("us_fourwave.csv:", us4.shape)
print(us4.groupby("wave")[core_names].apply(lambda d: d.notna().all(axis=1).sum()).rename("complete_16"))
print("\nparty x wave:\n", pd.crosstab(us4.wave, us4.party))

# ---- US full-23 early waves ----------------------------------------------------
all_items = core_items + EXTRA
early = [load_us(y, all_items) for y in (1995, 2003, 2013)]
usE = pd.concat(early, ignore_index=True)
all_names = core_names + [i for (_, i, _, _) in EXTRA]
usE.to_csv(DATA / "us_full23_early.csv", index=False)
print("\nus_full23_early.csv:", usE.shape,
      "| complete-23 by wave:",
      usE.groupby("wave")[all_names].apply(lambda d: d.notna().all(axis=1).sum()).to_dict())
