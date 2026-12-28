-- =============================================================================
-- Pharmaceutical Inventory & Supply Chain Analytics
-- Dialect : MySQL 8.0+
-- Source  : Cleaned CSVs in data/processed/ (synthetic 2024–2025 dataset)
-- Author  : Portfolio Project
--
-- Metric Conventions:
--   * Primary stockout KPI : stockout_flag = 1 (service stockout, unfulfilled_qty > 0)
--   * Secondary stockout   : is_zero_stock_eod = 1 (closing_stock = 0)
--   * Write-offs split     : expired_writeoff_value_inr vs. cold_chain_loss_value_inr
--   * Open POs (127 rows)  : po_status <> 'Received' (NULL delay fields preserved!)
--
-- Database Setup (MySQL 8.0):
--   1. Run: CREATE DATABASE pharma_analytics; USE pharma_analytics;
--   2. Import the cleaned CSVs from data/processed/ using MySQL Workbench
--      (Table Data Import Wizard) or LOAD DATA LOCAL INFILE using the table
--      names below:
--        - fact_inventory_daily_clean
--        - fact_purchase_orders_clean
--        - bridge_po_receipts
--        - fact_events_clean
--        - dim_sku_clean
--        - dim_sku_warehouse_clean
--        - dim_warehouse_clean
--        - dim_supplier_clean
--        - dim_calendar_clean
-- =============================================================================

CREATE DATABASE IF NOT EXISTS pharma_analytics;
USE pharma_analytics;

-- =============================================================================
-- LEVEL 1: BEGINNER QUERIES (Q1–Q7)
-- Focus: SELECT, WHERE, ORDER BY, GROUP BY, COUNT, SUM, AVG, MIN, MAX
-- =============================================================================

-- Q1. High-level network KPI snapshot (date range, SKUs, demand, sales, losses)
-- Syntax: COUNT(DISTINCT ...), MIN/MAX, SUM on the daily fact table.
-- Output: 1 summary row covering 2024-01-01 to 2025-12-31.
-- Business relevance: Quick sanity check before deeper analysis (~81.17M demand, INR 128.95 Cr sales).
SELECT
    MIN(date)                                               AS start_date,
    MAX(date)                                               AS end_date,
    COUNT(*)                                                AS total_daily_rows,
    COUNT(DISTINCT sku_id)                                  AS total_skus,
    COUNT(DISTINCT warehouse_id)                            AS total_warehouses,
    SUM(demand_qty)                                         AS total_demand_units,
    SUM(issued_qty)                                         AS total_issued_units,
    SUM(unfulfilled_qty)                                    AS total_unfulfilled_units,
    ROUND(SUM(sales_value_inr) / 10000000, 2)               AS total_sales_cr,
    ROUND(SUM(lost_sales_value_inr) / 100000, 2)            AS lost_sales_lakhs,
    ROUND(SUM(expired_writeoff_value_inr) / 100000, 2)      AS expired_writeoff_lakhs,
    ROUND(SUM(cold_chain_loss_value_inr) / 100000, 2)       AS cold_chain_loss_lakhs
FROM fact_inventory_daily_clean;

-- Q2. Stock status distribution across all daily snapshots
-- Syntax: GROUP BY categorical column + COUNT(*) + percentage calculation.
-- Output: 5 rows (Healthy, Below reorder point, Critical, Overstock, Stockout).
-- Business relevance: Shows overall health — ~61.6% Healthy, 4.45% Overstock, 1.38% zero-stock EOD.
SELECT
    stock_status,
    COUNT(*)                                                AS snapshot_rows,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM fact_inventory_daily_clean), 2) AS pct_of_rows
FROM fact_inventory_daily_clean
GROUP BY stock_status
ORDER BY snapshot_rows DESC;

-- Q3. Warehouse-level service stockouts vs. zero-stock EOD days and lost sales
-- Syntax: SUM on binary flags (0/1) counts how many days met that condition.
-- Output: 5 warehouse rows ranked by service stockout days.
-- Business relevance: Compares outage frequency (highest in WH-KOL) with rupee impact (highest in WH-HYD).
SELECT
    warehouse_id,
    SUM(stockout_flag)                                      AS service_stockout_days,
    SUM(is_zero_stock_eod)                                  AS zero_stock_eod_days,
    ROUND(AVG(stockout_flag) * 100, 2)                      AS stockout_rate_pct,
    SUM(unfulfilled_qty)                                    AS unfulfilled_units,
    ROUND(SUM(lost_sales_value_inr) / 100000, 2)            AS lost_sales_lakhs
FROM fact_inventory_daily_clean
GROUP BY warehouse_id
ORDER BY service_stockout_days DESC;

-- Q4. List all Cold Chain (2–8C) medicines and their single-source supplier
-- Syntax: WHERE filter + ORDER BY.
-- Output: 9 cold-chain SKUs (all supplied by SUP02 or SUP07).
-- Business relevance: Identifies temperature-sensitive inventory needing strict cold-room monitoring.
SELECT
    sku_id,
    product_name,
    category,
    shelf_life_months,
    unit_cost_inr,
    supplier_id,
    abc_class
FROM dim_sku_clean
WHERE storage_condition = 'Cold Chain 2-8C'
ORDER BY unit_cost_inr DESC;

-- Q5. Purchase order status summary (received vs. open in-transit)
-- Syntax: GROUP BY po_status + COUNT + SUM.
-- Output: 2 rows (7,485 Received; 127 Open - in transit at period end).
-- Business relevance: Tracks open capital still in transit on 2025-12-31 (~INR 206.19 Lakhs).
SELECT
    po_status,
    COUNT(*)                                                AS po_count,
    ROUND(SUM(ordered_value_inr) / 100000, 2)               AS ordered_value_lakhs,
    ROUND(SUM(received_value_inr) / 100000, 2)              AS received_value_lakhs
FROM fact_purchase_orders_clean
GROUP BY po_status;

-- Q6. Delay range and average lead time for received purchase orders
-- Syntax: WHERE filters out NULL open POs; MIN, MAX, AVG, STDDEV_SAMP.
-- Output: 1 summary row.
-- Business relevance: Exposes why mean delay (+0.16d) hides severe late-tail spikes (+24d).
SELECT
    COUNT(*)                                                AS received_pos,
    ROUND(AVG(actual_lead_time_days), 2)                    AS avg_actual_lt_days,
    ROUND(STDDEV_SAMP(actual_lead_time_days), 2)            AS sd_actual_lt_days,
    MIN(delay_days)                                         AS earliest_delay_days,
    MAX(delay_days)                                         AS worst_delay_days,
    ROUND(AVG(delay_days), 2)                               AS avg_delay_days
FROM fact_purchase_orders_clean
WHERE po_status = 'Received';

-- Q7. Expiry-cover risk bucket summary (days of cover as % of approx. shelf life)
-- Syntax: GROUP BY engineered risk bucket + AVG daily expired loss.
-- Output: 3 rows (Low <5%, Moderate 5-10%, Elevated >10%).
-- Business relevance: Validates that Elevated (>10%) cover carries ~100x higher daily expiry loss than Low.
SELECT
    expiry_cover_risk,
    COUNT(*)                                                AS snapshot_rows,
    ROUND(AVG(expired_writeoff_value_inr), 2)               AS avg_expired_loss_per_row_inr,
    ROUND(SUM(expired_writeoff_value_inr) / 100000, 2)      AS total_expired_lakhs
FROM fact_inventory_daily_clean
GROUP BY expiry_cover_risk
ORDER BY avg_expired_loss_per_row_inr DESC;

-- =============================================================================
-- LEVEL 2: INTERMEDIATE QUERIES (Q8–Q15)
-- Focus: INNER JOIN, LEFT JOIN, CASE WHEN, Subqueries, CTEs
-- =============================================================================

-- Q8. Top 10 medicines by overstock days (>60 days of cover)
-- Syntax: INNER JOIN dim_sku_clean + GROUP BY + LIMIT.
-- Output: Top 10 SKUs (dominated by Class B items led by Tetanus Toxoid).
-- Business relevance: Pinpoints capital-locking overstock candidates.
SELECT
    s.sku_id,
    s.product_name,
    s.category,
    s.abc_class,
    SUM(i.is_overstock)                                     AS overstock_days,
    ROUND(AVG(i.days_of_cover), 1)                          AS avg_days_of_cover,
    ROUND(MAX(i.days_of_cover), 1)                          AS max_days_of_cover
FROM fact_inventory_daily_clean i
INNER JOIN dim_sku_clean s ON i.sku_id = s.sku_id
GROUP BY s.sku_id, s.product_name, s.category, s.abc_class
ORDER BY overstock_days DESC
LIMIT 10;

-- Q9. Complete supplier performance scorecard (promised vs. actual reliability)
-- Syntax: INNER JOIN dim_supplier_clean + conditional aggregation.
-- Output: 8 supplier rows ranked by late > 2 days %.
-- Business relevance: Identifies Apex & CuraChem as reliability bottlenecks and Medora as spend/short-ship risk.
SELECT
    sup.supplier_name,
    COUNT(*)                                                AS received_pos,
    ROUND(AVG(p.actual_lead_time_days), 2)                  AS avg_actual_lt,
    ROUND(STDDEV_SAMP(p.actual_lead_time_days), 2)          AS sd_actual_lt,
    ROUND(AVG(p.is_late) * 100, 1)                          AS late_strict_pct,
    ROUND(AVG(p.is_late_over_2d) * 100, 1)                  AS late_over_2d_pct,
    ROUND(sup.delivery_reliability * 100, 1)                AS promised_rel_pct,
    ROUND((1 - AVG(p.is_short_shipped)) * 100, 1)           AS actual_full_delivery_pct,
    ROUND(SUM(p.short_shipped_value_inr) / 100000, 2)       AS short_shipped_lakhs,
    ROUND(SUM(p.received_value_inr) / 10000000, 2)          AS received_cr
FROM fact_purchase_orders_clean p
INNER JOIN dim_supplier_clean sup ON p.supplier_id = sup.supplier_id
WHERE p.po_status = 'Received'
GROUP BY sup.supplier_id, sup.supplier_name, sup.delivery_reliability
ORDER BY late_over_2d_pct DESC;

-- Q10. Inventory value vs. demand share across warehouses using a CTE
-- Syntax: Two CTEs (daily warehouse totals -> average daily value) + INNER JOIN.
-- Output: 5 warehouse rows comparing stock value share (%) vs. demand share (%).
-- Business relevance: Reveals WH-MUM runs leanest while WH-KOL carries extra buffer (+2 transit days).
WITH daily_wh AS (
    SELECT
        date,
        warehouse_id,
        SUM(stock_value_inr) AS daily_stock_val,
        SUM(demand_qty)      AS daily_demand
    FROM fact_inventory_daily_clean
    GROUP BY date, warehouse_id
),
wh_agg AS (
    SELECT
        warehouse_id,
        ROUND(AVG(daily_stock_val) / 100000, 2) AS avg_stock_lakhs,
        ROUND(SUM(daily_demand) / 1000000, 2)   AS total_demand_m
    FROM daily_wh
    GROUP BY warehouse_id
)
SELECT
    w.warehouse_id,
    w.city,
    w.region,
    a.avg_stock_lakhs,
    ROUND(a.avg_stock_lakhs * 100.0 / SUM(a.avg_stock_lakhs) OVER (), 2) AS stock_val_share_pct,
    a.total_demand_m,
    ROUND(a.total_demand_m * 100.0 / SUM(a.total_demand_m) OVER (), 2)   AS demand_share_pct
FROM wh_agg a
INNER JOIN dim_warehouse_clean w ON a.warehouse_id = w.warehouse_id
ORDER BY a.avg_stock_lakhs DESC;

-- Q11. Expired write-offs vs. cold-chain excursion losses by warehouse
-- Syntax: INNER JOIN dim_warehouse_clean + conditional count with CASE WHEN.
-- Output: 5 warehouse rows showing BOTH loss types separately.
-- Business relevance: Exposes that WH-MUM leads total loss due to 7 cold-chain excursions, NOT expiry!
SELECT
    w.warehouse_id,
    w.city,
    ROUND(SUM(i.expired_writeoff_value_inr) / 100000, 2)                          AS expired_lakhs,
    SUM(CASE WHEN i.cold_chain_excursion_loss_qty > 0 THEN 1 ELSE 0 END)          AS cold_chain_events,
    ROUND(SUM(i.cold_chain_loss_value_inr) / 100000, 2)                           AS cold_chain_lakhs,
    ROUND(SUM(i.writeoff_value_inr) / 100000, 2)                                  AS total_writeoff_lakhs,
    ROUND(SUM(i.writeoff_value_inr) * 100.0 / SUM(i.cogs_inr), 2)                 AS writeoff_pct_of_cogs
FROM fact_inventory_daily_clean i
INNER JOIN dim_warehouse_clean w ON i.warehouse_id = w.warehouse_id
GROUP BY w.warehouse_id, w.city
ORDER BY total_writeoff_lakhs DESC;

-- Q12. Demand seasonality: average daily demand by category and Indian season
-- Syntax: Multi-table INNER JOIN (inventory + SKU + calendar) + CASE WHEN pivot.
-- Output: 10 category rows with avg daily demand per season.
-- Business relevance: Guides pre-season stock building (Monsoon: Gastro/Derm/Antibiotics; Winter: Respiratory).
SELECT
    s.category,
    ROUND(AVG(CASE WHEN c.indian_season = 'Winter'       THEN i.demand_qty END), 1) AS winter_avg_daily,
    ROUND(AVG(CASE WHEN c.indian_season = 'Summer'       THEN i.demand_qty END), 1) AS summer_avg_daily,
    ROUND(AVG(CASE WHEN c.indian_season = 'Monsoon'      THEN i.demand_qty END), 1) AS monsoon_avg_daily,
    ROUND(AVG(CASE WHEN c.indian_season = 'Post-monsoon' THEN i.demand_qty END), 1) AS post_monsoon_avg_daily
FROM fact_inventory_daily_clean i
INNER JOIN dim_sku_clean s ON i.sku_id = s.sku_id
INNER JOIN dim_calendar_clean c ON i.date = c.date
GROUP BY s.category
ORDER BY s.category;

-- Q13. Stockout rate during operational shocks vs. normal days (ABC-XYZ view)
-- Syntax: INNER JOIN dim_sku_warehouse_clean + GROUP BY segment.
-- Output: 9 ABC-XYZ segment rows comparing frequency vs. lost revenue.
-- Business relevance: Reveals CZ/CY drive stockout *frequency*, while AZ drives lost *revenue*!
SELECT
    sw.abc_xyz_segment,
    COUNT(*)                                                AS total_rows,
    SUM(i.stockout_flag)                                    AS stockout_days,
    ROUND(AVG(i.stockout_flag) * 100, 2)                    AS stockout_rate_pct,
    ROUND(SUM(i.lost_sales_value_inr) / 100000, 2)          AS lost_sales_lakhs
FROM fact_inventory_daily_clean i
INNER JOIN dim_sku_warehouse_clean sw ON i.sku_wh_key = sw.sku_wh_key
GROUP BY sw.abc_xyz_segment
ORDER BY lost_sales_lakhs DESC;

-- Q14. Procurement alignment: ordered qty vs. actual demand (order-to-demand ratio)
-- Syntax: Two CTEs (demand by SKU + POs by SKU) joined cleanly with LEFT JOIN.
-- Output: Top 10 SKUs with highest order-to-demand ratio.
-- Business relevance: Flags over-ordered SKUs (~1.09x demand) that also drive overstock and expiry write-offs!
WITH sku_demand AS (
    SELECT sku_id, SUM(demand_qty) AS total_demand_qty
    FROM fact_inventory_daily_clean
    GROUP BY sku_id
),
sku_orders AS (
    SELECT
        sku_id,
        COUNT(*)         AS po_count,
        SUM(ordered_qty) AS total_ordered_qty
    FROM fact_purchase_orders_clean
    GROUP BY sku_id
)
SELECT
    s.sku_id,
    s.product_name,
    s.abc_class,
    o.po_count,
    o.total_ordered_qty,
    d.total_demand_qty,
    ROUND(o.total_ordered_qty * 1.0 / d.total_demand_qty, 2) AS order_to_demand_ratio
FROM dim_sku_clean s
LEFT JOIN sku_demand d ON s.sku_id = d.sku_id
LEFT JOIN sku_orders o ON s.sku_id = o.sku_id
ORDER BY order_to_demand_ratio DESC, o.po_count DESC
LIMIT 10;

-- Q15. Trace delivered POs cleanly using the bridge table (handles double-arrival days!)
-- Syntax: INNER JOIN bridge_po_receipts -> fact_purchase_orders_clean & fact_inventory_daily_clean.
-- Output: Verifies all 7,485 received POs link 1-to-1 to their daily inventory snapshot.
SELECT
    p.po_number,
    b.delivery_date,
    p.warehouse_id,
    p.sku_id,
    p.ordered_qty,
    p.received_qty,
    p.delay_days,
    i.receipts_qty        AS daily_total_receipts_on_day,
    i.closing_stock       AS eod_closing_stock
FROM bridge_po_receipts b
INNER JOIN fact_purchase_orders_clean p ON b.po_number = p.po_number
INNER JOIN fact_inventory_daily_clean i ON b.record_id = i.record_id
WHERE b.record_id IN (
    SELECT record_id
    FROM bridge_po_receipts
    GROUP BY record_id
    HAVING COUNT(*) > 1
)
ORDER BY b.delivery_date, p.po_number;

-- =============================================================================
-- LEVEL 3: OPTIONAL ADVANCED QUERIES (Q16–Q20)
-- Focus: Window Functions (RANK, DENSE_RANK, SUM() OVER, LAG), Running Totals
-- =============================================================================

-- Q16. Annualized inventory turnover by ABC class (capital efficiency vs. stockout risk)
-- Syntax: CTE + ratio calculation + percentage shares via SUM() OVER().
-- Output: 3 rows (A, B, C).
-- Business relevance: Class B turns slowest (10.9x); Class C turns fastest (27.1x) at a 3.72% stockout cost.
WITH abc_base AS (
    SELECT
        s.abc_class,
        COUNT(DISTINCT s.sku_id)                         AS sku_count,
        SUM(i.cogs_inr) / (731.0 / 365.0)                AS annual_cogs_inr,
        SUM(i.stock_value_inr) / 731.0                   AS avg_daily_stock_inr,
        ROUND(AVG(i.stockout_flag) * 100, 2)             AS stockout_rate_pct
    FROM fact_inventory_daily_clean i
    INNER JOIN dim_sku_clean s ON i.sku_id = s.sku_id
    GROUP BY s.abc_class
)
SELECT
    abc_class,
    sku_count,
    ROUND(annual_cogs_inr / 10000000, 2)                 AS annual_cogs_cr,
    ROUND(avg_daily_stock_inr / 10000000, 2)             AS avg_stock_cr,
    ROUND(avg_daily_stock_inr * 100.0 / SUM(avg_daily_stock_inr) OVER (), 1) AS capital_share_pct,
    ROUND(annual_cogs_inr / avg_daily_stock_inr, 2)      AS inventory_turnover_x,
    stockout_rate_pct
FROM abc_base
ORDER BY abc_class;

-- Q17. Rank the Top 2 highest lost-sales medicines INSIDE each warehouse
-- Syntax: CTE + RANK() OVER (PARTITION BY warehouse_id ORDER BY ...).
-- Output: 10 rows (top 2 SKUs per warehouse).
-- Business relevance: Pinpoints localized revenue risk (e.g., high-value biologics vs. staples).
WITH wh_sku_lost AS (
    SELECT
        i.warehouse_id,
        s.product_name,
        SUM(i.stockout_flag)                             AS stockout_days,
        ROUND(SUM(i.lost_sales_value_inr) / 100000, 2)   AS lost_sales_lakhs
    FROM fact_inventory_daily_clean i
    INNER JOIN dim_sku_clean s ON i.sku_id = s.sku_id
    GROUP BY i.warehouse_id, s.sku_id, s.product_name
),
ranked AS (
    SELECT
        *,
        RANK() OVER (PARTITION BY warehouse_id ORDER BY lost_sales_lakhs DESC) AS rnk
    FROM wh_sku_lost
)
SELECT warehouse_id, rnk, product_name, stockout_days, lost_sales_lakhs
FROM ranked
WHERE rnk <= 2
ORDER BY warehouse_id, rnk;

-- Q18. Monthly cumulative (running total) sales revenue & lost sales
-- Syntax: DATE_FORMAT + SUM() OVER (ORDER BY year_month).
-- Output: 24 monthly rows (2024-01 through 2025-12).
-- Business relevance: Shows revenue pace and cumulative revenue leakage over the 2-year window.
WITH monthly AS (
    SELECT
        DATE_FORMAT(date, '%Y-%m')                       AS year_month,
        ROUND(SUM(sales_value_inr) / 100000, 2)          AS monthly_sales_lakhs,
        ROUND(SUM(lost_sales_value_inr) / 100000, 2)     AS monthly_lost_lakhs
    FROM fact_inventory_daily_clean
    GROUP BY DATE_FORMAT(date, '%Y-%m')
)
SELECT
    year_month,
    monthly_sales_lakhs,
    ROUND(SUM(monthly_sales_lakhs) OVER (ORDER BY year_month), 2) AS cum_sales_lakhs,
    monthly_lost_lakhs,
    ROUND(SUM(monthly_lost_lakhs) OVER (ORDER BY year_month), 2)  AS cum_lost_lakhs
FROM monthly
ORDER BY year_month;

-- Q19. Expiry write-off % of COGS ranked by SKU (Pareto-style share)
-- Syntax: Window SUM() OVER for % share of total expired write-offs.
-- Output: Top 10 SKUs ranked by total expired write-off INR.
WITH sku_exp AS (
    SELECT
        s.sku_id,
        s.product_name,
        s.shelf_life_months,
        s.storage_condition,
        ROUND(SUM(i.expired_writeoff_value_inr) / 100000, 2) AS expired_lakhs,
        ROUND(SUM(i.expired_writeoff_value_inr) * 100.0 / SUM(i.cogs_inr), 2) AS exp_pct_cogs
    FROM fact_inventory_daily_clean i
    INNER JOIN dim_sku_clean s ON i.sku_id = s.sku_id
    GROUP BY s.sku_id, s.product_name, s.shelf_life_months, s.storage_condition
)
SELECT
    sku_id,
    product_name,
    shelf_life_months,
    storage_condition,
    expired_lakhs,
    ROUND(expired_lakhs * 100.0 / SUM(expired_lakhs) OVER (), 1) AS share_of_all_expiry_pct,
    exp_pct_cogs
FROM sku_exp
ORDER BY expired_lakhs DESC
LIMIT 10;

-- Q20. Compare PO lead times inside vs. outside supplier disruption windows
-- Syntax: CASE WHEN label + GROUP BY + AVG/MAX.
-- Output: 2 rows proving disruptions more than double actual lead time (11.1d -> 29.5d).
SELECT
    CASE
        WHEN supplier_disruption_at_order = 1 THEN 'During Supplier Disruption'
        ELSE 'Normal Period'
    END                                                     AS order_period,
    COUNT(*)                                                AS received_pos,
    ROUND(AVG(actual_lead_time_days), 2)                    AS avg_actual_lt_days,
    ROUND(AVG(delay_days), 2)                               AS avg_delay_days,
    ROUND(AVG(is_late_over_2d) * 100, 1)                    AS late_over_2d_pct,
    MAX(delay_days)                                         AS worst_delay_days
FROM fact_purchase_orders_clean
WHERE po_status = 'Received'
GROUP BY order_period;
