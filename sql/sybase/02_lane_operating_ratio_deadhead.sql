-- ============================================================================
-- Strong Tower Consulting | Freight TMS Read-Only SQL Audit Script
-- Audit Template : Lane Operating Ratio & Deadhead Margin Breakdown
-- SQL Dialect    : SAP SQL Anywhere / Sybase ASE
-- Lookback       : Last 30 days | Row Cap: 250
-- Safety Posture : Strictly READ-ONLY (SELECT / CTE only, zero DDL/DML writes)
-- Read Protection: AT ISOLATION READ UNCOMMITTED (ASE); SQL Anywhere uses isolation_level = 0
-- ============================================================================

WITH load_revenue AS (
    SELECT
        inv.load_id,
        SUM(COALESCE(inv.linehaul_amount, 0)) AS linehaul_usd,
        SUM(COALESCE(inv.fsc_amount, 0)) AS fsc_usd,
        SUM(COALESCE(inv.accessorial_amount, 0)) AS accessorial_usd,
        SUM(COALESCE(inv.total_amount, 0)) AS total_revenue
    FROM dba.invoices AS inv
    WHERE UPPER(COALESCE(NULLIF(LTRIM(RTRIM(inv.status)), ''), '')) NOT IN ('VOID', 'CANCELLED')
    GROUP BY inv.load_id
),
load_driver_cost AS (
    SELECT
        ds.load_id,
        SUM(COALESCE(ds.gross_pay, 0)) AS driver_pay_usd
    FROM dba.driver_settlements AS ds
    WHERE COALESCE(ds.void_flag, 0) = 0
    GROUP BY ds.load_id
)
SELECT TOP 250
    l.origin_state,
    l.dest_state,
    COUNT(DISTINCT l.load_id) AS load_count,
    SUM(COALESCE(l.loaded_miles, 0)) AS loaded_miles,
    SUM(COALESCE(l.empty_miles, 0)) AS empty_miles,
    CAST(100.0 * SUM(COALESCE(l.empty_miles, 0)) / NULLIF(SUM(COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)), 0) AS DECIMAL(12, 2)) AS deadhead_pct,
    CAST(SUM(COALESCE(lr.total_revenue, 0)) AS DECIMAL(12, 2)) AS total_revenue_usd,
    CAST(SUM(COALESCE(lc.driver_pay_usd, 0) + COALESCE(l.fuel_and_maint_cost, 0)) AS DECIMAL(12, 2)) AS direct_cost_usd,
    CAST(SUM(COALESCE(lr.total_revenue, 0)) - SUM(COALESCE(lc.driver_pay_usd, 0) + COALESCE(l.fuel_and_maint_cost, 0)) AS DECIMAL(12, 2)) AS gross_margin_usd,
    CAST(SUM(COALESCE(lr.total_revenue, 0)) / NULLIF(SUM(COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)), 0) AS DECIMAL(12, 3)) AS rev_per_total_mile,
    CAST(100.0 * SUM(COALESCE(lc.driver_pay_usd, 0) + COALESCE(l.fuel_and_maint_cost, 0)) / NULLIF(SUM(COALESCE(lr.total_revenue, 0)), 0) AS DECIMAL(12, 2)) AS lane_operating_ratio_pct
FROM dba.loads AS l
LEFT JOIN load_revenue AS lr
    ON lr.load_id = l.load_id
LEFT JOIN load_driver_cost AS lc
    ON lc.load_id = l.load_id
WHERE l.load_date >= DATEADD(day, -30, GETDATE())
  AND UPPER(COALESCE(NULLIF(LTRIM(RTRIM(l.status)), ''), '')) IN ('DELIVERED', 'COMPLETED', 'BILLED')
GROUP BY l.origin_state, l.dest_state
HAVING COUNT(DISTINCT l.load_id) >= 3
ORDER BY lane_operating_ratio_pct DESC, total_revenue_usd DESC
AT ISOLATION READ UNCOMMITTED;
