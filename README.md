# conflict[README.md](https://github.com/user-attachments/files/36535234/README.md)
# Replication package

**Paper:** *Natal Versus Affinal Intergenerational Conflict and Married Women's Depressive Symptoms in South Korea: The Moderating Role of Marital Quality*

This repository contains the analysis code needed to reproduce every table and figure in the manuscript. It is provided for peer review and replication. No author-identifying information is included.

---

## Contents

| File | Description |
|------|-------------|
| `replication.do` | Stata do-file that builds all variables and reproduces Tables 1–5, Figure 1, and the supplementary statistics cited in the text. |
| `README.md` | This file. |

The dataset itself is **not** included (see Data access below).

---

## Data access

The study uses the **Korean Longitudinal Survey of Women and Families (KLoWF)**, a nationally representative panel survey of Korean women conducted by the **Korean Women's Development Institute (KWDI)**. The data are **publicly available** to researchers free of charge from the official KLoWF site:

- <https://klowf.kwdi.re.kr/>

After registering and agreeing to the data-use terms, users can download the raw wave files and the integrated panel data. The analysis uses **Waves 1–8** in individual-level long format. The code expects a single merged file:

```
<project folder>/data/klowf_01_08_p_L.dta
```

Because KLoWF's terms do not permit third-party redistribution of the microdata, the data file is not posted here; it must be obtained directly from KWDI. All variable construction needed to go from the raw KLoWF variables to the analytic file is contained in `replication.do`.

---

## Software and requirements

- **Stata**, version 15 or later.
- Core results use **built-in commands only** (`xtreg, fe`; `alpha`; `pwcorr`; `test`; `lincom`; `twoway`).
- Formatted table export is **optional** and uses `esttab` from the `estout` package (`ssc install estout`). If `estout` is not installed, the script skips the export and all estimates still print to the log.

---

## How to reproduce the results

1. Obtain the KLoWF Waves 1–8 individual long file from KWDI and save it as `data/klowf_01_08_p_L.dta` inside your project folder.
2. Open `replication.do` and set the single path global at the top:
   ```stata
   global root "/path/to/project"
   ```
3. Run the do-file. Output is written to `<project folder>/output/`:
   - `replication.log` — full numeric output (all tables and supplementary statistics)
   - `figure1.png`, `figure1.pdf` — Figure 1
   - `table2.rtf`–`table5.rtf` — formatted tables (only if `estout` is installed)

Each block of output is labelled (`===== TABLE 2 =====`, etc.) so it can be matched to the manuscript.

---

## What the code reproduces

| Manuscript element | Section in `replication.do` |
|--------------------|-----------------------------|
| Table 1 — Descriptive statistics | `TABLE 1` |
| Table 2 — Main fixed-effects models | `TABLE 2` |
| Table 3 — Domain-specific associations | `TABLE 3` |
| Table 4 — Marital quality as a moderator | `TABLE 4` |
| Figure 1 — Predicted CES-D by in-law conflict × marital quality | `FIGURE 1` |
| Table 5 — Domain-specific moderation | `TABLE 5` |
| Scale reliabilities, sample waterfall, equal-moderation test, conflict correlation, age robustness | `SECTION 9` |

---

## Measurement notes

- **Outcome.** Depressive symptoms are measured with the 10-item CES-D short form (4-point frequency scale; two positively worded items reverse-scored; range 0–30).
- **Conflict.** Eight life-domain items for the natal parents and eight for the parents-in-law, recoded so that higher values indicate more frequent conflict. The main index is a four-domain core (economic, husband-related, relatives, lifestyle) applicable to essentially all respondents.
- **Marital quality.** A four-item baseline (first-observed) measure, used at its baseline value to avoid reverse causation from current depressive symptoms.
- **Sample gating.** Conflict items were asked only when the relevant parents were alive. The analytic sample is therefore defined by observed conflict, not by anomalous attrition; the construction waterfall in Section 9 documents this step by step.
- **Estimator.** Individual fixed-effects linear models with wave fixed effects and standard errors clustered on the individual.
