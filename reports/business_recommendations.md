# Pharmaceutical Inventory & Supply Chain Optimization — Business Report

> **Disclosure:** All findings in this report are derived from a **100% synthetic dataset** simulating two years (2024–2025) of Indian pharmaceutical distribution operations ([source](https://github.com/chandanc5525/pharma-inventory-optimization)). Financial figures are explicitly tagged as **simulated operational values** or **calculated analytical estimates**. Operational recommendations are analytical inputs and do not replace regulated pharmaceutical QA, clinical, or statutory compliance decisions.

---

## 1. Executive Summary

Over 2024–2025, the simulated distributor fulfilled **79.78M of 81.17M demanded units** (**98.29% unit fill rate**), generating **INR 128.95 Crore** in sales and **INR 23.33 Crore** in gross profit (**18.09% margin**) while turning average inventory (**INR 3.65 Crore/day**) **14.46× per year**.

Despite a strong headline fill rate, five targeted inefficiencies drive **INR 5.96 Crore** in combined operational costs and estimated lost revenue:

1. **Class C Procurement Paradox:** Class C items represent only **4.9% of spend** (`INR 5.37 Cr`) yet generate **53.2% of all purchase orders** (`4,047 / 7,612`), pushing **fixed ordering cost (`INR 2.50 Cr`)** to **1.56× holding cost (`INR 1.61 Cr`)**.
2. **Stockout Frequency vs. Revenue Risk:** Class C (`CZ`/`CY`/`CX`) and **Analgesics** drive outage *days*, whereas **`AZ` (`INR 36.64L`)** and **Medora Biotech (`INR 45.27L`)** drive almost half of **lost sales revenue (`INR 100.96L`)** despite low outage rates.
3. **Acute Shock Exposure & Single-Sourcing:** Disease outbreaks spike stockout risk **13.54×** (`16.07%` vs. `1.19%`), and 4 supplier disruptions more than double actual lead times (**11.1d → 29.5d**), hitting all 5 warehouses at once because **every SKU is single-sourced**.
4. **Excess Cover Fuels Expiry:** `45–60d` + `60d+` inventory cover drives **71.1% (`INR 47.98L`)** of all **expired write-offs (`INR 67.49L`)** — concentrated in Class B `(s,Q)` overstock and *Influenza Vaccine PFS* (`INR 8.73L`, 12-month shelf life).
5. **Concentrated Cold-Chain Failures:** Just **19 cold-chain excursion events** destroy **INR 16.72L** (`19.9%` of total write-offs), with **7 events in Mumbai (`WH-MUM`, `INR 8.72L` — 52.2%)**.

---

## 2. Business Problem

Management faces seven linked supply chain challenges: frequent stockouts on select medicines, avoidable expiry losses, late and inconsistent supplier deliveries, uneven warehouse inventory distribution, working capital tied up in excess stock, fluctuating seasonal/shock demand, and procurement quantities not fully aligned with true demand.

---

## 3. Dataset Description

* **Grain & Coverage:** 2024-01-01 to 2025-12-31 (`731` days, 2024 leap year) across **5 warehouses**, **60 SKUs** (10 therapeutic categories), and **8 single-source suppliers**.
* **Tables (Star Schema):** `fact_inventory_daily` (`219,300` rows), `fact_purchase_orders` (`7,612` rows: `7,485` received, `127` open in transit), `fact_events` (`60` events: `30` tender bursts, `26` outbreaks, `4` supplier disruptions), plus 5 dimension tables (`dim_calendar`, `dim_sku`, `dim_warehouse`, `dim_supplier`, `dim_sku_warehouse`).
* **Verification:** `0` duplicates, `0` orphan foreign keys, exact stock/demand balances on every row, and reconciled receipts (`78,202,893` units).

---

## 4. Methodology

1. **Audit & Understanding (`01_data_understanding.ipynb`):** Verified PKs/FKs, intentional nulls, stockout definitions, and batch-expiry limitations before modelling.
2. **Cleaning & Feature Engineering (`02_data_cleaning.ipynb`):** Parsed dates, cast nullable columns to `Int64`, built `bridge_po_receipts.csv` for the 2 double-arrival PO days, split `writeoff_value_inr` into **expired** vs. **cold-chain** losses, engineered `stockout_streak_days`, `delay_bucket`, `is_late_over_2d`, and the `cover_to_shelf_life_pct` expiry-risk proxy.
3. **Python EDA (`03`–`06`):** Investigated Inventory & Stockouts, Demand & Seasonality, Expiry & Cold-Chain Loss, and Suppliers, Procurement & Financials (22 Matplotlib charts + 23 summary CSVs).
4. **MySQL Analysis (`sql/pharma_analysis.sql`):** 20 reproducible MySQL 8.0 queries (Beginner → Intermediate → Optional Advanced window functions).
5. **Power BI Blueprint (`dashboard/POWER_BI_BUILD_GUIDE.md`):** Star-schema model, verified DAX measures, and 4-page dashboard layout.

*Primary metric rule:* **Service stockout days (`stockout_flag = 1`, `2,998` rows)** is the primary stockout KPI, reported alongside zero-stock EOD days (`closing_stock = 0`, `3,029` rows).

---

## 5. Key Analytical Findings (Summary)

| Area | Key Verified Metric |
|---|---|
| Service Level | **98.29%** unit fill rate (`2,998` service stockout days; `812` episodes, avg `3.69d`, max **`28d`**) |
| Capital & Turnover | Avg daily stock: **INR 3.65 Cr**; Turnover: **14.46×/yr** (~25.2d value DIO) |
| Revenue & Margin | Sales: **INR 128.95 Cr**; COGS: **INR 105.62 Cr**; Gross Profit: **INR 23.33 Cr (18.09%)** |
| Write-Off Split | **Expired:** `INR 67.49L` (`786,222` units, 80.1%) \| **Cold-Chain:** `INR 16.72L` (`3,617` units, **19 events**, 19.9%) |
| Lost Sales (Est.) | **INR 100.96L** (`1,387,967` unfulfilled units at selling price) |
| Supplier Delays | Strict (`>0d`): **38.5%** \| Practical (`>2d`): **11.1%** \| Short-shipped: **8.2%** (`INR 297.02L`) |
| Ordering vs. Holding | Ordering cost: **INR 250.27L** vs. Holding cost: **INR 160.70L** (`1.56×` ratio) |

---

## 6. Inventory Inefficiencies

* **Overstock is concentrated in Class B `(s,Q)` items:** `9,754` rows (4.45%) exceed `60d` cover; **99.0% (`9,657` rows)** belong to Continuous Review `(s,Q)` and **all Top 10 overstock SKUs are Class B** (led by *Tetanus Toxoid*, `567d`, max `106d`).
* **ABC Efficiency Imbalance:** Class A ties up **77%** of capital (`INR 2.81 Cr`) at **14.93×** turnover (`0.42%` stockout rate). Class B turns slowest (**10.89×**, `34.3d` cover). Class C turns fastest (**27.10×**, `13.5d` cover) at the expense of a **3.72% stockout rate**.
* **Warehouse Tilt:** Mumbai (`WH-MUM`) runs leanest (`24.7d` cover, `1.22%` stockout rate), while Kolkata (`WH-KOL`) holds the heaviest relative buffer (`28.0d` cover, reflecting `+2 extra_transit_days`).

---

## 7. Stockout Problems

* **Acute Shock Multipliers:** Disease outbreaks jump stockout risk **13.54×** (`16.07%` vs. `1.19%`), supplier disruptions **4.85×**, and tender/promo bursts **2.19×**.
* **Censored Demand Trap:** Top Class C shortage items show `6.6%–9.4%` unfulfilled demand (e.g., *Aceclofenac 100mg* loses **9.41%** of customer demand). Planning from `issued_qty` instead of `demand_qty` silently under-forecasts them.
* **Longest Outages:** Six of the top 10 longest unbroken stockout streaks (`15–28` days, peaking at `WH-KOL-SKU0010` for 28 days) ended in **Jan 2025**, directly following **Apex Lifesciences' 40-day disruption (`2024-11-26` to `2025-01-04`)**.
* **Revenue Outlier:** *Trastuzumab 440mg* (`SKU0046`) has the **lowest unit demand (`6,331` units)**, **highest revenue (`INR 23.93 Cr`, 18.6%)**, **highest weekly CV (`0.504`)**, and **most Critical low-stock warning days (`718`)**.

---

## 8. Expiry & Cold-Chain Risks

* **Cold-Chain Disproportionality:** Cold Chain 2–8°C represents only **9 of 60 SKUs (15%)**, yet causes **INR 31.49L (37.4%)** of all write-offs (`14.77L` expiry + `16.72L` excursion).
* **Single-SKU Short-Shelf-Life Hotspot:** *Influenza Vaccine PFS* (`12`-month shelf life) generates **INR 8.73L** in expiry write-offs alone (**12.9%** of all expiry rupees).
* **Mumbai Cold-Room Alert:** Mumbai tops total write-offs (**INR 22.45L**) purely because **7 of 19 cold-chain excursions** occurred there (**INR 8.72L — 52.2%** of all cold-chain losses).
* **Excess Cover Drives Expiry:** Moving from `0–15d` to `60d+` cover drives expiry frequency from **0.5% to 93.7%** and daily average loss from **INR 0.01 to INR 202.76/day**. `Elevated (>10% shelf life)` days average **INR 624.06/day** vs. **INR 6.10/day** for `Low (<5%)`.
* **Regulatory Note:** Any expired or temperature-excursion stock must be quarantined and disposed of under regulated pharmaceutical procedures — never sold, redistributed, or dispensed.

---

## 9. Supplier Performance

| Supplier | Received POs | Avg LT (d) | LT SD (d) | Late >2d % | Max Delay (d) | Full Deliv. % | Short-Ship (INR L) | Spend (INR Cr) |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Apex Lifesciences | 1,025 | 19.93 | 6.11 | **29.9%** | **+24** | 80.6% | 49.72 | 9.36 |
| CuraChem Industries | 561 | 13.73 | 4.62 | **25.0%** | **+23** | 86.1% | 23.96 | 5.98 |
| BioSerum India | 163 | 17.02 | 2.90 | 22.7% | +8 | 85.9% | 23.73 | 4.58 |
| Medora Biotech | 894 | 15.49 | 4.09 | 17.1% | +17 | 91.5% | **131.32** | **45.98** |
| NovaCure Pharma | 664 | 11.34 | 3.26 | 11.9% | +12 | 89.5% | 23.86 | 7.90 |
| Vitalis Generics | 1,572 | 9.78 | 1.70 | 5.5% | +5 | 94.5% | 32.20 | 18.01 |
| Zenith Pharma Labs | 1,027 | 7.77 | 1.45 | 1.9% | +4 | 96.2% | 6.31 | 5.31 |
| Sunrise Formulations | 1,579 | 6.80 | 1.28 | **0.6%** | +3 | **97.3%** | 5.93 | 7.32 |

* **Disruption Impact:** On the `175` POs placed during disruption windows, mean actual lead time rose from **11.11d → 29.48d**, and `late >2d %` surged from **9.8% → 65.7%**.
* **Correlation:** Supplier `late >2d %` correlates moderately strongly with stockout rate (**`r = 0.542`**).

---

## 10. Procurement Observations

* **Class C micro-ordering:** `4,047` POs (`53.2%` of total) cover just `INR 5.37 Cr` (`4.9%` of spend), averaging **INR 13,000 per PO**.
* **Over-ordering loop:** Five SKUs ordered at **`1.09×` demand** (*Vildagliptin 50mg*, *Tetanus Toxoid*, *Influenza Vaccine PFS*, *Omeprazole 20mg*, *Calcium + D3*) directly overlap our top overstock and highest expiry-%-of-COGS lists.
* **Open exposure:** `127` POs remain in transit on `2025-12-31` (**INR 206.19L**), led by Medora Biotech (`INR 93.95L`, 17 POs).

---

## 11. Financial Implications

| Component (2024–2025) | INR Lakhs | INR Crore | Data Classification |
|---|---:|---:|---|
| Sales Revenue | 12,894.93 | 128.95 | Simulated actual |
| COGS | 10,561.72 | 105.62 | Simulated actual |
| Gross Profit (18.09%) | 2,333.21 | 23.33 | Calculated |
| Fixed Ordering Cost | 250.27 | 2.50 | Simulated actual |
| Holding Cost (22%/yr) | 160.70 | 1.61 | Simulated formula |
| Expired Write-Off (at cost) | 67.49 | 0.67 | Simulated actual |
| Cold-Chain Loss (at cost) | 16.72 | 0.17 | Simulated actual |
| Short-Shipped Value (at cost) | 297.02 | 2.97 | Simulated actual |
| Lost Sales Value (at price) | 100.96 | 1.01 | Estimated revenue |
| *Excess stock above 45d cover (avg/day)* | *14.69* | *0.15* | *Illustrative estimate* |
| *2-yr holding cost on >45d portion* | *6.47* | *0.06* | *Illustrative estimate* |

---

## 12. Business Recommendations (Prioritised)

1. **Batch & Consolidate Class C Purchase Orders (High Impact — Ordering Cost Pool: INR 250.3L):**
   * *Evidence:* Class C drives `53.2%` of POs for `4.9%` of spend.
   * *Action:* Move shelf-stable Class C SKUs from 14-day single-SKU ordering to multi-SKU vendor consolidation or 21–28 day review cycles, paired with slightly higher safety buffers for erratic `CZ` items.
2. **Qualify Backup Suppliers & Track Tail Delays (High Impact — Lost Sales: INR 101.0L; Short-Ships: INR 297.0L):**
   * *Evidence:* Every SKU is single-sourced; Medora Biotech drives `44.8%` of lost sales & `44.2%` of short-ships; Apex/CuraChem show `25–30%` late `>2d` rates and `+23–24d` tail delays.
   * *Action:* Prioritize dual-sourcing qualification for **Class A / Cold Chain** drugs (*Trastuzumab*, *Insulins*, vaccines), replace mean-delay KPIs with **`late >2d %` + `SD` + short-shipped INR**, and adjust safety stock for Apex/CuraChem SKUs.
3. **Audit Mumbai Cold-Room Infrastructure Immediately (Fast ROI — Cold-Chain Loss: INR 16.7L):**
   * *Evidence:* Mumbai alone suffered **7 of 19 excursions (`INR 8.72L`, 52.2%)**.
   * *Action:* Inspect cold-room temperature logging, door-open alarms, calibration logs, and backup power SOPs in `WH-MUM` first, then roll out continuous monitoring across all 5 hubs.
4. **Tighten Excess-Cover Caps on Class B & Short-Shelf-Life Vaccines (Capital + Expiry: INR 67.5L):**
   * *Evidence:* `45–60d` + `60d+` cover drive **71.1%** of expiry write-offs; 5 SKUs ordered at `1.09×` demand overlap top overstock/expiry lists; *Influenza Vaccine PFS* (`12m` shelf life) drives `12.9%` of all expiry loss.
   * *Action:* Cap order-up-to levels after seasonal peaks (especially Winter vaccines and Class B `(s,Q)` items), and review East-region transit times before adjusting Kolkata's buffer.
5. **Implement Seasonal Pre-Builds & Unconstrained Demand Tracking:**
   * *Evidence:* Monsoon peaks (`Gastro 114`, `Derm 113`, `Antibiotics 111`), Winter/Post-monsoon peaks (`Respiratory 113`, `Vaccines 111`), outbreaks (`13.54×` stockout risk), and up to `9.4%` censored sales gap.
   * *Action:* Feed **`demand_qty` (not `issued_qty`)** into replenishment planning and stage pre-season stock 3–4 weeks ahead of Monsoon and Winter.
6. **Upgrade ERP to Lot/Batch-Level Expiry Tracking:**
   * *Evidence:* Current data tracks only `latest_batch_expiry_date` (`min = 88d`), preventing 30/60/90-day near-expiry alerts and genuine FEFO picking.
   * *Action:* Capture `batch_no`, `mfg_date`, `expiry_date`, and `qty_remaining` per lot to enforce FEFO on valid unexpired stock and compliant quarantine/disposal of expired lots.

---

## 13. Project Limitations

1. **Synthetic Data:** Generated via simulation; does not represent actual pharmaceutical company transactions.
2. **No Batch-Level Stock Ledger:** Prevents true 30/60/90-day near-expiry valuation and exact FEFO simulation.
3. **No Customer-Level / Transfer-Cost Data:** Cannot distinguish hospital vs. retail pharmacy demand or quantify inter-warehouse freight costs.
4. **Single-Sourced, Fixed-Price Simulation:** Constant unit costs/prices (no inflation or supplier volume discounts), formulaic 22% holding rate, no backorders or generic substitution.
5. **No Explicit Upstream License:** Raw/processed CSVs are excluded from GitHub and documented via download steps in [data/README.md](../data/README.md).

---

## 14. Conclusion

By moving from raw operational tables to a verified star schema, Python EDA, MySQL analytics, and a 4-page Power BI blueprint, this project demonstrates how **targeted, evidence-backed decisions** outperform generic cost-cutting: consolidating Class C POs, addressing single-source supplier disruption exposure, auditing Mumbai's cold-room SOPs, capping excess cover on Class B and short-shelf-life vaccines, and capturing batch-level expiry data address the vast majority of avoidable supply-chain risk.
