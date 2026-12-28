# Pharmaceutical Inventory & Supply Chain Optimization

An end-to-end, beginner-to-intermediate **Data Analytics portfolio project** analysing two years (**2024–2025**) of **synthetic** pharmaceutical distribution operations across **5 Indian warehouses**, **60 medicines (10 therapeutic categories)**, and **8 single-source suppliers**.

> **Disclosure:** All data in this project is **100% synthetic**, sourced from [`chandanc5525/pharma-inventory-optimization`](https://github.com/chandanc5525/pharma-inventory-optimization). It does **not** represent real pharmaceutical company transactions. Raw and processed CSVs are excluded from Git; see [data/README.md](data/README.md) to reproduce locally.

---

## Business Problem
An Indian pharmaceutical distributor supplying pharmacies, hospitals, and medical stores wants to reduce avoidable losses and improve service levels across seven areas:
1. Inventory efficiency & capital tie-up
2. Stockout frequency, duration & shock triggers
3. Expiry write-offs & cold-chain excursions
4. Demand trends, seasonality & censored-sales gaps
5. Supplier reliability & disruption risk
6. Procurement alignment & ordering-cost drivers
7. Financial valuation & cost-reduction levers

---

## Key Headline Findings (2024–2025, Verified)

| Metric | Value | Insight |
|---|---:|---|
| Sales Revenue / Gross Profit | **INR 128.95 Cr / 23.33 Cr** | **18.09%** gross margin; demand grew **+4.1%/day YoY** |
| Avg Daily Inventory / Turnover | **INR 3.65 Cr / 14.46× yr** | Class B turns slowest (**10.89×**); Class A holds **77%** of capital |
| Unit Fill Rate / Stockouts | **98.29% / 2,998 days** | Disease outbreaks spike stockout risk **13.54×** |
| Lost Sales (Revenue Est.) | **INR 100.96 Lakhs** | **Medora Biotech** drives **44.8%** despite `0.57%` stockout rate |
| Write-Off Split | **INR 67.49L exp. / 16.72L CC** | Just **19 cold-chain events** = **19.9%** of loss (**7 in Mumbai!**) |
| Ordering vs. Holding Cost | **INR 250.27L / 160.70L** | Class C = **53.2% of POs** for only **4.9% of spend** |
| Supplier Tail Delays | **38.5% (>0d) / 11.1% (>2d)** | Disruptions push mean lead time **11.1d → 29.5d** |

---

## Visual Highlights

| Stockouts & Lost Sales | Indian Seasonality & Weekday Rhythm |
|---|---|
| ![Stockouts](outputs/charts/03_monthly_stockout_trend.png) | ![Seasonality](outputs/charts/04_seasonality_and_weekday.png) |

| Excess Cover Drives Expiry | Class C Procurement Paradox |
|---|---|
| ![Expiry vs Cover](outputs/charts/05_expiry_vs_days_of_cover.png) | ![Procurement Paradox](outputs/charts/06_procurement_po_vs_spend_abc.png) |

---

## Repository Structure

```text
pharma-inventory-analytics/
├── data/
│   ├── raw/                        # Gitignored raw CSVs (see data/README.md)
│   ├── processed/                  # Gitignored cleaned CSVs + bridge table
│   └── README.md                   # Download instructions, attribution & license note
├── notebooks/
│   ├── 01_data_understanding.ipynb # Audit, PK/FK checks, identities, limitations
│   ├── 02_data_cleaning.ipynb      # Type fixes, bridge table, feature engineering
│   ├── 03_inventory_analysis.ipynb # Overstock, turnover, stockouts, streaks, shocks
│   ├── 04_demand_analysis.ipynb    # Units vs. revenue, seasonality, volatility, gap
│   ├── 05_expiry_analysis.ipynb    # Split expiry vs. cold-chain losses & cover risk
│   └── 06_supplier_analysis.ipynb  # Scorecards, disruptions, procurement & P&L
├── sql/
│   └── pharma_analysis.sql         # 20 MySQL 8.0 queries (Beginner → Advanced)
├── outputs/
│   ├── charts/                     # 22 Matplotlib PNG visualisations
│   └── tables/                     # 23 exported summary CSV tables
├── dashboard/
│   ├── POWER_BI_BUILD_GUIDE.md     # Star schema, DAX measures & 4-page blueprint
│   └── dashboard_screenshots/      # Save exported .pbix page screenshots here
├── reports/
│   └── business_recommendations.md # Full 14-section business report
├── requirements.txt
└── .gitignore
```

---

## Technology Stack
* **Python** (Pandas, NumPy, Matplotlib) — cleaning, feature engineering, EDA & charts
* **MySQL 8.0** — 20 business queries covering aggregations, joins, CTEs, and window functions
* **Power BI** — 4-page interactive dashboard blueprint ([build guide](dashboard/POWER_BI_BUILD_GUIDE.md))
* **Git / GitHub** — version control & portfolio documentation

## Key Deliverables
* **Full Business Report:** [reports/business_recommendations.md](reports/business_recommendations.md)
* **MySQL Analysis Script (20 queries):** [sql/pharma_analysis.sql](sql/pharma_analysis.sql)
* **Power BI Blueprint & DAX Measures:** [dashboard/POWER_BI_BUILD_GUIDE.md](dashboard/POWER_BI_BUILD_GUIDE.md)

## Important Limitations
* **Synthetic data** — not actual company transactions.
* **No batch-level stock ledger** — `latest_batch_expiry_date` tracks only the newest batch (`min = 88d`), so true 30/60/90-day near-expiry valuation and FEFO simulation are not possible.
* **Single-sourced SKUs, fixed unit prices/costs, no customer or transfer-cost data.**
* **Metric Convention:** Primary stockout KPI = **service stockout days (`stockout_flag = 1`, `2,998` rows)**, tracked alongside zero-stock EOD days (`closing_stock = 0`, `3,029` rows).

## How to Run Locally
```bash
pip install -r requirements.txt
# Follow data/README.md to download the 9 raw CSVs into data/raw/
# Run notebooks 01 through 06 in order inside Jupyter or VS Code
```
