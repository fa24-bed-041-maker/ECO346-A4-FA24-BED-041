# ECO346 Assignment 4 — Fall 2026

**Registration Number:** FA24-BED-041  
**Focus District:** k = ((41 - 1) mod 126) + 1 = **41** → **Gujranwala** (`dist_code: 209`, Punjab)

This repository contains my R code and SVG figures for Assignment 4 on mapping household food insecurity (FIES ≥ 4) across Pakistan using PSLM 2019–20 survey data.

---

## Question 1: District Shares and the Join

- **Map units matched:** **126** out of **133** (7 units remain gray as *not surveyed*).
- **Districts with fewer than 50 households:** **7**

---

## Question 2: Two Classifications, Two Stories

- **Break values (5 classes, food-insecure %):**
  - **Quantile:** `0.66 | 6.37 | 9.72 | 14.33 | 21.06 | 58.78`
  - **Fisher-Jenks:** `0.66 | 7.69 | 15.06 | 23.45 | 34.82 | 58.78`
- **Figure:** `figures/q2_quantile_vs_jenks.svg`
- **Why they look different & which to publish (68 words):**  
  Quantile breaks force equal numbers of districts into each color, so lower-rate districts are split finely while severe rates from 21.06% to 58.78% are lumped into one dark bin. Fisher-Jenks groups similar values together, placing breaks at natural gaps and clearly isolating the highest-insecurity districts above 34.82%. I would publish the Fisher-Jenks map because it shows true severity instead of making moderate districts look extreme.

---

## Question 3: Province Against District

- **Survey-weighted provincial shares (Islamabad grouped with Punjab):**

| Province Code | Province | Food-Insecure Share (%) | Households (n) |
| :---: | :--- | :---: | :---: |
| 1 | Khyber Pakhtunkhwa | **9.0%** | 3,467 |
| 2 | Punjab (incl. Islamabad) | **12.7%** | 9,338 |
| 3 | Sindh | **13.8%** | 4,255 |
| 4 | Balochistan | **20.9%** | 1,879 |

- **Figure:** `figures/q3_province_vs_district.svg`
- **What the province map hides (61 words):**  
  The province map smooths away stark within-province gaps. Balochistan's average is 20.9%, yet that single shade hides Awaran at 58.8%, Barkhan at 49.9%, and Jaffarabad at 41.1%—more than double or nearly triple the provincial rate. Readers looking only at provincial averages would underestimate the severity of food insecurity in these pockets and overlook how unevenly need is distributed across districts.

---

## Question 4: Focus District (Gujranwala)

- **District:** **Gujranwala** (`dist_code: 209`, `pslm_prov: 2`)
- **Food-insecure share:** **9.7%** (`9.72%`)
- **Number of households:** **351**
- **Class (1 = lowest):** Quantile class **2** | Fisher-Jenks class **2**
- **Reliability & note to readers (64 words):**  
  Gujranwala's estimate of 9.7% is reliable enough to be colored like other major districts because it is based on 351 sampled households, well above the 50-household caution threshold. Readers should still be told that this is a survey-weighted estimate (FIES ≥ 4) from PSLM 2019–20, so it carries normal sampling uncertainty and reflects household self-reports rather than an exact census count.

---

## Question 5: Critique and Redesign

- **Figure:** `figures/q5_redesign_ranked.svg`
- **Critique & redesign explanation (114 words):**  
  Three weaknesses of the Q2 quantile map are: (1) equal-count bins hide the skew, grouping rates from 21.06% to 58.78% into one class; (2) choropleth coloring treats small-sample districts (like Awaran, n = 45) visually the same as large-sample districts; and (3) land area dominates attention, letting large rural districts overshadow compact, populous ones. My redesigned ranked dot plot fixes the most serious weakness by displaying exact weighted rates for every district along a continuous axis while encoding sample size in dot size and color-coding the 7 districts with fewer than 50 households. What it gives up is geographic context—readers can no longer immediately see spatial clusters, neighboring districts, or provincial borders at a glance.
