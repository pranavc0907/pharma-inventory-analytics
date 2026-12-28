# 💊 Pharmaceutical Inventory & Supply Chain Optimization

**Where does a pharma distributor lose money, and what causes it?**

This data analytics portfolio project studies two years (2024–2025) of distribution operations across **5 Indian warehouses**, **60 medicines** in **10 therapeutic categories**, and **8 suppliers**.

`Python` · `Pandas` · `NumPy` · `Matplotlib` · `MySQL 8.0` · `Power BI`

> ⚠️ **The data is 100% synthetic.** It comes from [`chandanc5525/pharma-inventory-optimization`](https://github.com/chandanc5525/pharma-inventory-optimization) and does not represent any real company.

**Quick links:** [Business report](reports/business_recommendations.md) · [SQL queries](sql/pharma_analysis.sql) · [Power BI guide](dashboard/POWER_BI_BUILD_GUIDE.md) · [Data setup](data/README.md)

---

## 🎯 The Problem

A distributor supplying pharmacies, hospitals and medical stores wants to cut avoidable losses and serve customers better. The project asks:

| Area | Question |
|---|---|
| Inventory | How much money is tied up in stock? |
| Stockouts | How often do medicines run out, for how long, and why? |
| Expiry & cold chain | How much stock is written off? |
| Demand | What are the trends and seasons, and where do sales data hide unmet demand? |
| Suppliers | Who is unreliable or prone to disruption? |
| Procurement | Is purchasing aligned with need, and what drives ordering cost? |
| Finance | Where can costs be reduced? |

---

## 📊 Key Findings (2024–2025)

### Business at a glance

| Metric | Value |
|---|---:|
| Sales revenue | ₹128.95 Cr |
| Gross profit (18.09% margin) | ₹23.33 Cr |
| Average daily inventory | ₹3.65 Cr |
| Inventory turnover | 14.46× per year |
| Unit fill rate | 98.29% |
| Estimated lost sales | ₹100.96 lakh |

### What stands out

- **Outbreaks are a major risk.** Disease outbreaks raise the risk of a stockout **13.54×**. There were 2,998 stockout days in total.
- **Lost sales are concentrated.** **Medora Biotech** accounts for **44.8%** of lost sales, despite a stockout rate of only 0.57%.
- **A few cold-chain failures are costly.** Just **19 events** (7 in Mumbai) caused **19.9%** of write-off value: ₹16.72 lakh, against ₹67.49 lakh from expiry.
- **Small items create much of the ordering work.** Class C makes up **53.2% of purchase orders** but only **4.9% of spend**.
- **Ordering costs exceed holding costs.** ₹250.27 lakh against ₹160.70 lakh.
- **Capital is concentrated.** Class A holds **77%** of it, while Class B turns slowest (10.89×).
- **Supplier delays have a long tail.** **38.5%** of orders are late, and **11.1%** by more than 2 days. Disruptions raise mean lead time from 11.1 to 29.5 days.
- **Demand is growing.** Daily demand rose **4.1%** year on year.

---

## 📈 Charts

| Monthly stockouts | Seasonality and weekday patterns |
|---|---|
| ![Monthly stockout trend](outputs/charts/03_monthly_stockout_trend.png) | ![Seasonality and weekday demand](outputs/charts/04_seasonality_and_weekday.png) |

| Expiry vs. days of cover | Class C purchase orders vs. spend |
|---|---|
| ![Expiry vs days of cover](outputs/charts/05_expiry_vs_days_of_cover.png) | ![Purchase orders vs spend by ABC class](outputs/charts/06_procurement_po_vs_spend_abc.png) |

---

## 🚀 Run It Locally

1. Install the requirements:
   ```bash
   pip install -r requirements.txt
   ```
2. Follow [data/README.md](data/README.md) to download the 9 raw CSVs into `data/raw/`.
3. Run notebooks `01` to `06` in order, using Jupyter or VS Code.

Raw and processed CSVs are not stored in Git.

---

## 🗂️ Project Structure

```text
pharma-inventory-analytics/
├── data/
│   ├── raw/                  # Raw CSVs (gitignored)
│   ├── processed/            # Cleaned CSVs and bridge table (gitignored)
│   └── README.md             # Download steps, attribution and license note
├── notebooks/
│   ├── 01_data_understanding.ipynb    # Audit, key checks, limitations
│   ├── 02_data_cleaning.ipynb         # Type fixes, bridge table, features
│   ├── 03_inventory_analysis.ipynb    # Overstock, turnover, stockouts, shocks
│   ├── 04_demand_analysis.ipynb       # Seasonality, volatility, demand gap
│   ├── 05_expiry_analysis.ipynb       # Expiry and cold-chain losses
│   └── 06_supplier_analysis.ipynb     # Scorecards, disruptions, procurement, P&L
├── sql/
│   └── pharma_analysis.sql   # 20 queries, beginner to advanced
├── outputs/
│   ├── charts/               # 22 charts
│   └── tables/               # 23 summary tables
├── dashboard/
│   ├── POWER_BI_BUILD_GUIDE.md        # Star schema, DAX, 4-page blueprint
│   └── dashboard_screenshots/         # For exported dashboard pages
├── reports/
│   └── business_recommendations.md    # 14-section business report
├── requirements.txt
└── .gitignore
```

---

## ⚠️ Limitations

- The data is synthetic.
- There is no batch-level stock ledger. `latest_batch_expiry_date` tracks only the newest batch (minimum 88 days), so 30/60/90-day near-expiry valuation and FEFO (first expiry, first out) simulation are not possible.
- Each medicine has a single supplier, and unit prices and costs are fixed.
- There is no customer or transfer-cost data.
- **Stockout definition:** the main measure is service stockout days (`stockout_flag = 1`, 2,998 rows). Zero closing stock (`closing_stock = 0`, 3,029 rows) is tracked alongside it.
