# Power BI Dashboard Build Guide (4 Pages)

> **Honest Note:** Power BI `.pbix` files are proprietary binary files created inside **Power BI Desktop**. Save your finished file here as `dashboard/pharma_inventory_dashboard.pbix` and place exported page screenshots in `dashboard/dashboard_screenshots/`.

---

## 1. Data Loading & Star Schema Model

Import these **cleaned CSVs** from `data/processed/` (Home → Get Data → Text/CSV):
1. `fact_inventory_daily_clean.csv`
2. `fact_purchase_orders_clean.csv`
3. `bridge_po_receipts.csv` *(optional, for tracing POs to daily rows)*
4. `dim_calendar_clean.csv` *(Mark as Date Table using `date`!)*
5. `dim_sku_clean.csv`
6. `dim_warehouse_clean.csv`
7. `dim_supplier_clean.csv`
8. `dim_sku_warehouse_clean.csv`

### Relationships (All **One-to-Many `1:*`**, Single Cross-Filter Direction)
- `dim_calendar_clean[date]` → `fact_inventory_daily_clean[date]` *(Active)*
- `dim_calendar_clean[date]` → `fact_purchase_orders_clean[order_date]` *(Active)*
- `dim_calendar_clean[date]` → `fact_purchase_orders_clean[actual_delivery_date]` *(Inactive — activate with `USERELATIONSHIP` when needed)*
- `dim_sku_clean[sku_id]` → `dim_sku_warehouse_clean[sku_id]`
- `dim_warehouse_clean[warehouse_id]` → `dim_sku_warehouse_clean[warehouse_id]`
- `dim_sku_warehouse_clean[sku_wh_key]` → `fact_inventory_daily_clean[sku_wh_key]`
- `dim_sku_warehouse_clean[sku_wh_key]` → `fact_purchase_orders_clean[sku_wh_key]`
- `dim_supplier_clean[supplier_id]` → `fact_purchase_orders_clean[supplier_id]`
- `dim_supplier_clean[supplier_id]` → `fact_inventory_daily_clean[supplier_id]`

> **Data Limitation Warning:** Avoid connecting `dim_sku_clean` directly to both `fact_inventory_daily_clean` AND `dim_sku_warehouse_clean` at the same time (Power BI will flag an ambiguous loop). Route SKU/warehouse filters through `dim_sku_warehouse_clean`, or use direct links cleanly without loops!

---

## 2. Create a `_Measures` Table (Copy-Paste DAX)

Go to **Home → Enter Data**, name the table `_Measures`, and add these verified measures:

```dax
// --- INVENTORY & STOCKOUTS ---
Avg Daily Stock Value (INR) =
AVERAGEX(
    VALUES(dim_calendar_clean[date]),
    CALCULATE(SUM(fact_inventory_daily_clean[stock_value_inr]))
)

Total Products = DISTINCTCOUNT(dim_sku_clean[sku_id])

Service Stockout Days =
SUM(fact_inventory_daily_clean[stockout_flag])

Zero Stock EOD Days =
SUM(fact_inventory_daily_clean[is_zero_stock_eod])

Service Stockout Rate % =
DIVIDE([Service Stockout Days], COUNTROWS(fact_inventory_daily_clean), 0)

Unit Fill Rate % =
DIVIDE(
    SUM(fact_inventory_daily_clean[issued_qty]),
    SUM(fact_inventory_daily_clean[demand_qty]),
    1
)

Healthy Stock Share % =
DIVIDE(
    CALCULATE(COUNTROWS(fact_inventory_daily_clean), fact_inventory_daily_clean[stock_status] = "Healthy"),
    COUNTROWS(fact_inventory_daily_clean),
    0
)

Annualized Inventory Turnover =
VAR DaysInContext = DISTINCTCOUNT(dim_calendar_clean[date])
VAR AnnualCOGS = DIVIDE(SUM(fact_inventory_daily_clean[cogs_inr]), DaysInContext / 365, 0)
RETURN DIVIDE(AnnualCOGS, [Avg Daily Stock Value (INR)], 0)

// --- EXPIRY & COLD-CHAIN LOSSES (SEPARATED!) ---
Expired Write-Off (INR) =
SUM(fact_inventory_daily_clean[expired_writeoff_value_inr])

Cold-Chain Loss (INR) =
SUM(fact_inventory_daily_clean[cold_chain_loss_value_inr])

Total Write-Off (INR) =
[Expired Write-Off (INR)] + [Cold-Chain Loss (INR)]

Elevated Expiry-Cover Days =
CALCULATE(
    COUNTROWS(fact_inventory_daily_clean),
    fact_inventory_daily_clean[expiry_cover_risk] = "Elevated (>10%)"
)

// --- DEMAND & LOST SALES ---
Total Demand Units = SUM(fact_inventory_daily_clean[demand_qty])
Total Sales (INR) = SUM(fact_inventory_daily_clean[sales_value_inr])
Lost Sales Value (INR) = SUM(fact_inventory_daily_clean[lost_sales_value_inr])

// --- SUPPLIERS & PROCUREMENT ---
Received POs =
CALCULATE(COUNTROWS(fact_purchase_orders_clean), fact_purchase_orders_clean[po_status] = "Received")

Open In-Transit POs =
CALCULATE(COUNTROWS(fact_purchase_orders_clean), fact_purchase_orders_clean[po_status] <> "Received")

PO Late >2d % =
DIVIDE(
    CALCULATE(COUNTROWS(fact_purchase_orders_clean), fact_purchase_orders_clean[po_status] = "Received", fact_purchase_orders_clean[is_late_over_2d] = 1),
    [Received POs],
    0
)

Avg Delivery Delay (Days) =
CALCULATE(AVERAGE(fact_purchase_orders_clean[delay_days]), fact_purchase_orders_clean[po_status] = "Received")

Short-Shipped Value (INR) =
CALCULATE(SUM(fact_purchase_orders_clean[short_shipped_value_inr]), fact_purchase_orders_clean[po_status] = "Received")

Procurement Spend Received (INR) =
CALCULATE(SUM(fact_purchase_orders_clean[received_value_inr]), fact_purchase_orders_clean[po_status] = "Received")
```

> **Honest KPI Note:** Because batch-level stock aging is absent from the source dataset (`latest_batch_expiry_date` minimum = `88 days`), **do NOT display a fake "Value Expiring in 30 Days" card**. Instead, show **`Expired Write-Off (INR)`**, **`Cold-Chain Loss (INR)`**, and **`Elevated Expiry-Cover Days (>10% shelf life)`**, with a small footnote explaining the batch-ledger limitation.

---

## 3. Recommended 4-Page Layout

**Global Slicers (top bar or collapsible left panel on every page):**
`Year` | `Indian Season` | `Warehouse` | `Category` | `ABC Class`

### Page 1: Executive Overview
- **KPI Cards (row 1):** Avg Daily Stock Value (`INR 3.65 Cr`), Total Products (`60`), Service Stockout Days (`2,998`), Total Write-Off (`INR 84.21L`), Inventory Turnover (`14.5×`), Healthy Stock Share (`61.6%`).
- **Visuals:**
  - Clustered Bar: Avg Daily Stock Value Share vs. Demand Share by Warehouse
  - Donut / Stacked Bar: Product `stock_status` Distribution
  - Combo Column + Line: Monthly Service Stockout Days & Lost Sales (INR)
  - Column Chart: 2-Year Inventory Cost Components (Ordering, Holding, Lost Sales, Expired, Cold-Chain)

### Page 2: Inventory Monitoring
- **Visuals:**
  - Horizontal Bar: Top 10 Overstock SKUs (`is_overstock` days, `>60d` cover)
  - Stacked Bar: Top 10 Understock SKUs (`Critical` vs. `Zero Stock EOD`)
  - Matrix Table: Warehouse × ABC Class (`Avg Days of Cover`, `Turnover`, `Stock Value`)
  - Scatter Plot: `Avg Days of Cover` vs. `Stockout Rate %` (sized by `Avg Stock Value`)

### Page 3: Expiry & Demand Analysis
- **Visuals:**
  - Stacked Bar: Write-Off Value by Warehouse (`Expired` vs. `Cold-Chain` — highlights Mumbai's 7 cold-chain events!)
  - Combo Chart: Days-of-Cover Band (`0–15d` to `60d+`) vs. Expiry Frequency % & Daily INR Loss
  - Line Chart: Monthly Average Daily Demand (`2024` vs. `2025`)
  - Matrix Heatmap: Category × Indian Season (`Avg Daily Demand`)
  - Table: Top 10 SKUs by `Expired Write-Off (INR)` + `Cold-Chain Loss (INR)` + footnote on batch-ledger gap

### Page 4: Supplier Performance
- **Visuals:**
  - KPI Cards: `Received POs (7,485)` | `Open In-Transit (127)` | `PO Late >2d % (11.1%)` | `Short-Shipped Value (INR 2.97 Cr)`
  - Horizontal Bar: `PO Late >2d %` by Supplier (color-coded red >20%, amber 5–20%, green <5%)
  - Clustered Bar: `Promised Reliability %` vs. `Actual Full-Delivery %` by Supplier
  - Scatter Plot: `PO Late >2d %` vs. `Service Stockout Rate %` (bubble = PO count)
  - Bar Chart: Received Procurement Spend (INR Cr) by Supplier + Tooltip showing `Max Delay Days` & `Short-Shipped INR`

---

## 4. Verification Checklist Before Screenshotting
Compare your Power BI Page 1 cards against our verified Python/MySQL numbers:
- `Avg Daily Stock Value`: **INR 364.74 Lakhs (INR 3.65 Cr)**
- `Service Stockout Days`: **2,998** (`Zero Stock EOD Days`: **3,029**)
- `Expired Write-Off`: **INR 67.49 Lakhs** | `Cold-Chain Loss`: **INR 16.72 Lakhs**
- `Received POs`: **7,485** | `Open In-Transit`: **127** | `PO Late >2d %`: **11.08%**
