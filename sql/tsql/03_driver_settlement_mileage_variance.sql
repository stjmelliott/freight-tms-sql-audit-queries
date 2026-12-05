-- ============================================================================
-- Strong Tower Consulting | Freight TMS Read-Only SQL Audit Script
-- Audit Template : Driver Settlement vs. Dispatch Mileage Variance Audit
-- SQL Dialect    : Microsoft SQL Server (T-SQL)
-- Lookback       : Last 30 days | Row Cap: 250
-- Safety Posture : Strictly READ-ONLY (SELECT / CTE only, zero DDL/DML writes)
-- Read Protection: WITH (NOLOCK) hints applied; target an AG read replica if available
-- ============================================================================

WITH settlement_rollup AS (
    SELECT
        ds.load_id,
        ds.driver_id,
        COUNT(*) AS settlement_lines,
        SUM(COALESCE(ds.paid_miles, 0)) AS total_paid_miles,
        SUM(COALESCE(ds.gross_pay, 0)) AS total_gross_pay,
        MAX(ds.settlement_date) AS last_settlement_date
    FROM [dbo].[driver_settlements] AS ds WITH (NOLOCK)
    WHERE COALESCE(ds.void_flag, 0) = 0
    GROUP BY ds.load_id, ds.driver_id
)
SELECT TOP (250)
    l.load_id,
    l.load_date,
    sr.driver_id,
    sr.settlement_lines,
    sr.last_settlement_date,
    (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)) AS dispatch_total_miles,
    sr.total_paid_miles AS paid_miles,
    (COALESCE(sr.total_paid_miles, 0) - (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0))) AS mile_variance,
    CAST(100.0 * ABS((COALESCE(sr.total_paid_miles, 0) - (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)))) / NULLIF((COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)), 0) AS DECIMAL(12, 2)) AS variance_pct,
    CAST(sr.total_gross_pay AS DECIMAL(12, 2)) AS total_gross_pay_usd,
    CAST((COALESCE(sr.total_paid_miles, 0) - (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0))) * (sr.total_gross_pay / NULLIF(sr.total_paid_miles, 0)) AS DECIMAL(12, 2)) AS est_dollar_variance_usd,
    CASE
        WHEN sr.settlement_lines > 1 THEN 'MULTIPLE_SETTLEMENT_LINES'
        WHEN (COALESCE(sr.total_paid_miles, 0) - (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0))) >= 25 THEN 'OVERPAID_MILES'
        WHEN (COALESCE(sr.total_paid_miles, 0) - (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0))) <= -25 THEN 'UNDERPAID_MILES'
        ELSE 'PERCENT_VARIANCE_ALERT'
    END AS audit_flag
FROM [dbo].[loads] AS l WITH (NOLOCK)
INNER JOIN settlement_rollup AS sr
    ON sr.load_id = l.load_id
WHERE l.load_date >= DATEADD(DAY, -30, CAST(GETDATE() AS DATE))
  AND (
      ABS((COALESCE(sr.total_paid_miles, 0) - (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)))) >= 25
      OR (100.0 * ABS((COALESCE(sr.total_paid_miles, 0) - (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)))) / NULLIF((COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)), 0)) >= 5.0
      OR sr.settlement_lines > 1
  )
ORDER BY ABS((COALESCE(sr.total_paid_miles, 0) - (COALESCE(l.loaded_miles, 0) + COALESCE(l.empty_miles, 0)))) DESC, sr.settlement_lines DESC;
