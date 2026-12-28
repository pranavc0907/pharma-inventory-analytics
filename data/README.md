# Dataset Setup & Attribution

## Source
This project uses the synthetic pharmaceutical warehouse inventory dataset published at:
- **Repository:** https://github.com/chandanc5525/pharma-inventory-optimization

> **Important Disclosure:** This dataset is **100% synthetic** (generated from a day-by-day simulation of an Indian pharmaceutical distributor covering 2024-01-01 to 2025-12-31). It does **not** represent actual pharmaceutical company transactions.
>
> **License Note:** As of inspection, the upstream repository does not include an explicit open-source license file. Therefore, raw CSV files are **not committed** to this repository (excluded via `.gitignore`), and `fact_inventory_daily.csv` also exceeds GitHub's 50 MB recommended file-size threshold.

## How to Download Locally
1. Clone or download the dataset files from the `Dataset/` folder of the upstream repository:
   ```bash
   git clone --depth 1 https://github.com/chandanc5525/pharma-inventory-optimization.git temp_repo
   ```
2. Copy the 9 CSV files into `data/raw/` (do **not** modify these files):
   - `fact_inventory_daily.csv` (219,300 rows, ~54 MB)
   - `fact_purchase_orders.csv` (7,612 rows, ~1.1 MB)
   - `fact_events.csv` (60 rows)
   - `dim_sku_warehouse.csv` (300 rows)
   - `dim_sku.csv` (60 rows)
   - `dim_warehouse.csv` (5 rows)
   - `dim_supplier.csv` (8 rows)
   - `dim_calendar.csv` (731 rows)
   - `data_dictionary.csv` (142 rows)
3. Delete `temp_repo` once copied.

## Golden Rule
Files inside `data/raw/` are **read-only**. All cleaned tables and engineered features are saved separately inside `data/processed/`.
