# Zippto Night Owl: Unit Economics, Experiment Readout & Strategic Recommendation

**Live Dashboard:** https://public.tableau.com/app/profile/vikram.jain2915/viz/ZipptoNightOwlAnalytics_17983952610960/Dashboard1?publish=yes  
**Repository Structure:**
- `Data_cleaning.ipynb` — Data quality audit, UTC-to-IST standardization, deduplication, refund linking & cost-sheet join
- `Experiment_analysis.ipynb` — A/B test SRM & balance checks, hypothesis tests, 95% confidence intervals & weekly novelty analysis
- `Bonus_analysis.ipynb` — Daytime habit spillover (Difference-in-Differences) & 4-week demand forecast (Weeks 17–20)
- `schema_and_load.sql` — MySQL database schema, bulk CSV ingestion & audit log
- `12_business_questions.sql` — SQL queries answering all 12 business questions
- `unit_economics.sql` — Margin waterfall by hour band, city, and experiment group

---

## M6: Executive CFO Memo

**TO:** Chief Financial Officer, Zippto  
**FROM:** Data Analytics Team  
**DATE:** December 27, 2026  
**SUBJECT:** Decision on Midnight–4 AM Delivery ("Night Owl") & Free-Delivery Subsidy  

### Decision: **CONDITIONAL CONTINUE — End the Free-Delivery Subsidy Immediately, Retain Night Operations in Bengaluru & Mumbai, and Pause Gurugram & Hyderabad.**

Midnight delivery is **not** inherently broken—it is currently bleeding cash (`-₹21.52` contribution margin per night order overall, `-₹631,513` net loss over 8 weeks) because of two solvable issues: **(1) an unprofitable ₹25 delivery-fee waiver**, and **(2) low order density in Gurugram and Hyderabad**.

### 3 Pieces of Hard Evidence
1. **Variable Unit Economics Are Positive (`+₹48.71/order`), But Fixed Dark-Store Costs (`₹2,300/store-night`) Require High Order Density:**
   - Every night order generates `+₹48.71` after product margin (`22%`), discounts, rider cost (`₹58`), and packaging (`₹7`).
   - However, across 16 night-enabled stores over 56 nights (`896` store-nights = `₹2,060,800` fixed cost), **Bengaluru (`-₹1.77/order`, `10,070` orders)** and **Mumbai (`-₹9.41/order`, `8,973` orders)** are nearly break-even, whereas **Hyderabad (`-₹52.14/order`)** and **Gurugram (`-₹50.65/order`)** lose over `₹50` per order due to insufficient volume (`~22.6` orders/store-night vs. `45.0` in Bengaluru).
2. **Bengaluru Control Is Already Profitable (`+₹7.38/order`), While the Free-Delivery Subsidy Destroys Margin (`-30.96%` Margin/User):**
   - Although waiving the `₹25` delivery fee lifted night orders/user by `+14.85%` (`0.6501` → `0.7467`, $p = 1.66 \times 10^{-10}$), it produced **zero statistically significant lift in new user conversion** (`21.18%` vs. `21.53%`, $p = 0.3773$) and left AOV flat (`₹474.54` vs. `₹475.54`).
   - Giving away the `₹25` delivery fee slashed variable margin per night order by `-39.89%` (`₹61.99` → `₹37.26`) and reduced variable margin per assigned user by `-₹12.48` (`-30.96%`, $p = 5.50 \times 10^{-48}$). Without the subsidy, **Bengaluru's Control group already earns `+₹7.38` net contribution margin per night order** (and Mumbai Control is nearly break-even at `-₹1.41/order`).
3. **The Free-Delivery Lift Was a Pure Novelty Effect That Vanished by Week 8, and There Is No Daytime Halo Effect:**
   - Free delivery's order lift spiked in **Week 1 (`+36.57%`)** and **Week 2 (`+27.19%`)**, then decayed steadily to **`+7.47%` in Week 7** and **`-0.03%` in Week 8** (`0.0842` vs. `0.0843` orders/user), while Control volume grew organically (`0.0794` → `0.0843`).
   - Night users do **not** order more during the day (`3.4391` vs. `3.4373` post-launch daytime orders/user, $p = 0.9602$; Difference-in-Differences change `-0.0530`, $p = 0.0889$). However, night users exhibit an **`85.72%` repeat rate** (`7,687` of `8,968` night buyers placed 2+ orders), proving organic habit retention without fee subsidies.

### Key Risks & Mitigations
- **Churn Risk When Ending Free Delivery:** Removing the `₹25` waiver may cause a short-term dip in order frequency among price-sensitive repeat buyers. *Mitigation:* Introduce a minimum order threshold (e.g., free delivery only above `₹599`) instead of a blanket waiver so basket margin covers the `₹58` rider fee.
- **Fixed Cost Stranding in Gurugram & Hyderabad:** Pausing midnight shifts in Gurugram and Hyderabad (`8` stores) immediately saves **`₹1,030,400` per 8 weeks** (`₹18,400/night`). *Mitigation:* Consolidate midnight coverage into 1–2 high-density hub dark stores per city rather than staffing all 4 stores per city overnight.
- **Higher Night Refund Rate (`2.72%` vs. `1.81%` Day):** Night orders see `+0.91 pp` higher refund rates, likely due to late-night stockouts or picking errors. *Mitigation:* Tighten midnight inventory sync and picker QA checks.

---

## M1: Data Quality Audit & Fixes

| Issue Identified | Scope / Rows Affected | Root Cause & Impact | Fix Applied & Post-Clean Count |
| :--- | :--- | :--- | :--- |
| **Raw Dataset Baseline** | `340,249` raw rows | Orders across 16 weeks (`Aug 3 – Nov 22, 2026`) | Starting raw count: `340,249` |
| **Mixed UTC & IST Timestamps** | **`102,224` rows** (`legacy_pos`) | `legacy_pos` records were stamped in UTC (`...Z`), `5h 30m` behind IST (`app`), which would misclassify `18:30–22:29 UTC` orders out of the `00:00–04:00 IST` window | Converted all `Z` timestamps from UTC to `Asia/Kolkata` (`+05:30`) *before* deduplicating or filtering |
| **Inconsistent City Spellings** | `13` raw city variants | Mixed casing and aliases (`BLR`, `Bangalore`, `bengaluru`, `Bombay`, `mumbai`, `Gurgaon`, `gurugram`, `Hyd`, `hyderabad`) | Standardized all variants to `Bengaluru`, `Mumbai`, `Gurugram`, `Hyderabad` and verified 100% match with `stores.csv` |
| **Duplicate Order Rows** | **`3,702` rows removed** | `1,133` exact full-row duplicates + `2,569` cross-system duplicate `order_id`s logged in both `app` (IST) and `legacy_pos` (UTC) | Deduplicated on `order_id` (retaining `app` record) after timestamp & city normalization (`336,547` rows remaining) |
| **Internal Test Orders** | **`900` rows removed** | `917` raw rows had `is_test = True` (`17` were duplicates already dropped above; `900` unique test rows remained) | Filtered out `is_test == True` (`335,647` rows remaining) |
| **Refunds as Separate `-R` Rows** | **`10,005` refund rows** | Refunds were logged as negative GMV rows (`Oxxxxxxx-R`, `status = REFUNDED`) linked to delivered orders | Stripped `-R` suffix, summed refunded GMV per parent `order_id`, and joined `refunded_gmv` & `net_gmv` onto delivered orders |
| **Cancelled Orders** | **`8,661` rows excluded** | `status = CANCELLED` orders are excluded per brief ("delivered orders only") | Filtered to `status == 'DELIVERED'` → **`316,981` final cleaned delivered orders** |

---

## M2: Unit Economics Waterfall (Post-Launch: `>= 2026-09-28`)

*Formula: `Net Revenue = 22% × (GMV - Discount) + Delivery Fee`; `Variable Margin = Net Revenue - Rider Cost - Packaging (₹7)`; `Net Contribution Margin = Variable Margin - Fixed Night Store Cost (₹2,300/store-night across 16 stores × 56 nights = ₹2,060,800)`.*

### By Hour Band
| Hour Band | Orders | Avg GMV | Avg Discount | Delivery Fee | Net Revenue | Rider Cost | Packaging | Variable Margin / Order | Fixed Store Cost / Order | Net Margin / Order |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **Night (00:00–03:59)** | `29,343` | `₹475.08` | `₹10.84` | `₹11.58` | `₹113.71` | `₹58.00` | `₹7.00` | **`+₹48.71`** | `₹70.23` | **`-₹21.52`** |
| **Daytime (06:00–21:59)** | `129,727` | `₹575.28` | `₹11.73` | `₹15.00` | `₹138.98` | `₹34.00` | `₹7.00` | **`+₹97.98`** | `₹0.00` | **`+₹97.98`** |
| **Late Evening (22:00–23:59)** | `14,656` | `₹575.48` | `₹11.74` | `₹15.00` | `₹139.02` | `₹42.00` | `₹7.00` | **`+₹90.02`** | `₹0.00` | **`+₹90.02`** |

### Night Orders (`00:00–03:59`) by City & Experiment Group
| City | Night Orders | Variable Margin / Order | Fixed Store Cost / Order | Blended Net Margin / Order | Control Net Margin / Order (`₹25` Fee) | Free-Delivery Net Margin / Order (`₹0` Fee) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Bengaluru** | `10,070` | `+₹49.39` | `₹51.16` | **`-₹1.77`** | **`+₹7.38`** | `-₹9.88` |
| **Mumbai** | `8,973` | `+₹48.01` | `₹57.42` | **`-₹9.41`** | **`-₹1.41`** | `-₹16.04` |
| **Gurugram** | `5,239` | `+₹47.68` | `₹98.34` | **`-₹50.65`** | **`-₹46.93`** | `-₹53.77` |
| **Hyderabad** | `5,061` | `+₹49.65` | `₹101.80` | **`-₹52.14`** | **`-₹43.79`** | `-₹59.71` |

---

## M3: Answers to the 12 Business Questions

*(Full SQL queries are in `sql/02_12_business_questions.sql`.)*

| # | Business Question | Answer |
| :- | :--- | :--- |
| **1** | Delivered orders after cleaning (all 16 weeks) | **`316,981`** |
| **2** | Net GMV (GMV minus refunds) by city since launch, ranked | **1. Bengaluru:** `₹32,123,771.74` <br> **2. Mumbai:** `₹29,164,027.49` <br> **3. Gurugram:** `₹17,017,372.66` <br> **4. Hyderabad:** `₹16,815,852.52` |
| **3** | Share of orders since launch that are night orders (%) | **`16.89%`** (`29,343` of `173,726` orders) |
| **4** | Average order value (GMV) of night and of day orders since launch | **Night:** `₹475.08` \| **Day:** `₹575.30` |
| **5** | On-time % (delivered within promised minutes) for night and day orders | **Night:** `80.31%` \| **Day:** `66.58%` |
| **6** | Contribution margin per order for night and day orders since launch | **Night:** `-₹21.52` \| **Day:** `+₹97.17` |
| **7** | City with most negative contribution margin per night order | **Hyderabad** (`-₹52.14` per night order) |
| **8** | Night repeat rate (% of night customers since launch with 2+ night orders) | **`85.72%`** (`7,687` of `8,968` night customers) |
| **9** | Refund rate (refunded GMV as % of GMV) for night and day orders | **Night:** `2.72%` \| **Day:** `1.81%` |
| **10** | Duplicate order rows removed | **`3,702`** |
| **11** | Raw rows stamped in UTC | **`102,224`** |
| **12** | Night orders per assigned user (free-delivery vs. control) & % lift | **Control:** `0.6501` \| **Free Delivery:** `0.7467` \| **Lift:** **`+14.86%`** |

---

## M4: Experiment Statistical Readout (`free_delivery` vs. `control`)

- **Randomization & Balance Checks:**
  - **Sample Ratio Mismatch (SRM):** `20,902` Control (`49.77%`) vs. `21,098` Free Delivery (`50.23%`), $\chi^2 = 0.9147$, **$p = 0.3389$** (valid 50/50 split).
  - **City Balance:** $\chi^2 = 2.4062$, **$p = 0.4925$** across all 4 cities.
  - **Pre-Launch Baseline (Weeks 1–8):** Orders/user (`3.4141` vs. `3.4076`, $p = 0.8257$) and GMV/user (`₹1,972.91` vs. `₹1,961.78`, $p = 0.5337$) show zero pre-existing bias.

| Metric (Post-Launch Intent-to-Treat) | Control (`n=20,902`) | Free Delivery (`n=21,098`) | Absolute Lift | Relative Lift | 95% Confidence Interval | p-value |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Night Conversion Rate (%)** | `21.18%` | `21.53%` | `+0.35 pp` | `+1.67%` | `[-0.43%, +1.14%]` | `0.3773` (NS) |
| **Night Orders / Assigned User** | `0.6501` | `0.7467` | `+0.0966` | **`+14.85%`** | `[+0.0670, +0.1262]` | `1.66e-10` |
| **Night AOV / Order (GMV)** | `₹474.54` | `₹475.54` | `+₹0.99` | `+0.21%` | `[-₹4.19, +₹6.18]` | `0.7072` (NS) |
| **Variable Margin / Night Order** | `+₹61.99` | `+₹37.26` | `-₹24.73` | **`-39.89%`** | `[-₹25.86, -₹23.59]` | `< 1e-16` |
| **Variable Margin / Assigned User** | `+₹40.30` | `+₹27.82` | `-₹12.48` | **`-30.96%`** | `[-₹14.16, -₹10.80]` | `5.50e-48` |
| **Net Margin / User (incl. Store Cost)** | `-₹9.00` | `-₹21.02` | `-₹12.02` | `-133.57%` | `[-₹13.70, -₹10.34]` | `1.16e-44` |

- **Novelty Effect Over Weeks 1–8:** Relative order lift started at **`+36.57%` (Week 1)** and **`+27.19%` (Week 2)**, dropped to **`+12.05%` (Week 3)**, **`+7.47%` (Week 7)**, and reached **`-0.03%` (Week 8)** (`0.0842` vs. `0.0843`), confirming the treatment lift was temporary novelty while Control demand grew steadily on its own.

---

## Bonus Analysis (+30 Points)

1. **Do Night Users Order More During the Day Too?**
   - **No.** Post-launch daytime orders per user are nearly identical for Night Users (`3.4391`) vs. Day-Only Users (`3.4373`, $+0.05\%$, $p = 0.9602$).
   - **Causal Difference-in-Differences (DiD):** Comparing Pre-Launch to Post-Launch daytime order changes gives a DiD estimate of **`-0.0530` orders/user ($p = 0.0889$)**, confirming no positive daytime habit spillover. Similarly, `free_delivery` had no significant effect on daytime orders (`3.4539` vs. `3.4213`, $p = 0.2752$).
2. **4-Week Night Demand Forecast (Weeks 17–20: Nov 23 – Dec 20, 2026):**
   - Linear trend extrapolation across the 8 post-launch weeks projects **`13,433` night orders** (`₹63,80,399` GMV) and **`-₹376,467` net loss** under current subsidies:
     - **Bengaluru:** `4,442` orders (`1,148` Wk 17 → `1,073` Wk 20), `₹2,120,193` GMV, `-₹38,205` net margin
     - **Mumbai:** `4,240` orders (`1,075` → `1,045`), `₹2,005,227` GMV, `-₹54,048` net margin
     - **Gurugram:** `2,503` orders (`633` → `619`), `₹1,179,993` GMV, `-₹138,235` net margin
     - **Hyderabad:** `2,248` orders (`580` → `544`), `₹1,074,985` GMV, `-₹145,979` net margin

---

## M7: AI Judgment & Verification Log

- **Where AI Helped:** Accelerated boilerplate generation for Pandas timezone parsing (`Asia/Kolkata`), Welch's t-test / Newcombe confidence interval functions in `scipy.stats`, and multi-CTE SQL queries for cross-joining the 16 night-enabled stores against 56 post-launch nights (`store_nights`).
- **How AI Output Was Verified:** Every data transformation was audited with explicit before/after row-count assertions (`340,249` raw → `316,981` delivered), cross-checked across two independent engines (Python Pandas vs. MySQL SQL queries), and validated against sum invariants (e.g., verifying city night orders `10,070 + 8,973 + 5,239 + 5,061` equaled exact total night orders `29,343` and experiment arm night orders `13,589 + 15,754`).
- **Specific Place AI Was Wrong (and How It Was Caught):**
  1. **Naive Duplicate Detection:** An initial `df.duplicated()` check only flagged `1,133` exact duplicate rows because `2,569` duplicate orders were logged across both `app` (IST) and `legacy_pos` (UTC) with different timestamp strings and lowercase city names (`mumbai` vs. `Mumbai`). Standardizing timestamps to IST and normalizing city names *before* deduplicating on `order_id` uncovered all **`3,702`** true duplicate rows.
  2. **Jupyter State Contamination & Vectorized Timezone Parsing:** AI initially suggested `pd.to_datetime(orders['created_at'], utc=True)` across the whole column (which threw a `ValueError` on non-`Z` IST strings) and relied on an in-memory `orders` variable across cells (which initially showed `0` duplicates removed after an earlier cell had already mutated `orders`). Reloading `orders.csv` cleanly at the top of the cleaning cell and masking `is_utc_raw` resolved both issues.
