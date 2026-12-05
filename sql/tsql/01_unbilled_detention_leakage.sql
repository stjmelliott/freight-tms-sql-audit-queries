-- ============================================================================
-- Strong Tower Consulting | Freight TMS Read-Only SQL Audit Script
-- Audit Template : Unbilled Detention & Accessorial Revenue Leakage
-- SQL Dialect    : Microsoft SQL Server (T-SQL)
-- Lookback       : Last 30 days | Row Cap: 250
-- Safety Posture : Strictly READ-ONLY (SELECT / CTE only, zero DDL/DML writes)
-- Read Protection: WITH (NOLOCK) hints applied; target an AG read replica if available
-- ============================================================================

WITH stop_dwell AS (
    SELECT
        l.load_id,
        l.load_date,
        s.stop_id,
        s.stop_sequence,
        s.stop_type,
        c.customer_id,
        c.customer_name,
        s.actual_arrive_ts,
        s.actual_depart_ts,
        DATEDIFF(MINUTE, s.actual_arrive_ts, s.actual_depart_ts) AS dwell_minutes
    FROM [dbo].[stops] AS s WITH (NOLOCK)
    INNER JOIN [dbo].[loads] AS l WITH (NOLOCK)
        ON l.load_id = s.load_id
    INNER JOIN [dbo].[customers] AS c WITH (NOLOCK)
        ON c.customer_id = l.customer_id
    WHERE l.load_date >= DATEADD(DAY, -30, CAST(GETDATE() AS DATE))
      AND s.actual_arrive_ts IS NOT NULL
      AND s.actual_depart_ts IS NOT NULL
      AND s.actual_depart_ts > s.actual_arrive_ts
      AND DATEDIFF(MINUTE, s.actual_arrive_ts, s.actual_depart_ts) > 120
),
billed_detention AS (
    SELECT
        il.load_id,
        SUM(COALESCE(il.charge_amount, 0)) AS billed_detention_usd,
        COUNT(*) AS detention_line_count
    FROM [dbo].[invoice_lines] AS il WITH (NOLOCK)
    WHERE UPPER(COALESCE(il.charge_code, '')) IN ('DET', 'DTL', 'DTU', 'DETENTION', 'LAY', 'WAIT')
    GROUP BY il.load_id
)
SELECT TOP (250)
    sd.load_id,
    sd.load_date,
    sd.customer_name,
    sd.stop_id,
    sd.stop_type,
    sd.dwell_minutes,
    120 AS free_time_minutes,
    CAST((sd.dwell_minutes - 120) / 60.0 AS DECIMAL(12, 2)) AS billable_detention_hrs,
    CAST(((sd.dwell_minutes - 120) / 60.0) * 75.00 AS DECIMAL(12, 2)) AS expected_detention_usd,
    CAST(COALESCE(bd.billed_detention_usd, 0) AS DECIMAL(12, 2)) AS billed_detention_usd,
    CAST((((sd.dwell_minutes - 120) / 60.0) * 75.00) - COALESCE(bd.billed_detention_usd, 0) AS DECIMAL(12, 2)) AS unbilled_leakage_usd,
    CASE
        WHEN COALESCE(bd.detention_line_count, 0) = 0 THEN 'ZERO_DETENTION_BILLED'
        ELSE 'UNDER_BILLED_DETENTION'
    END AS audit_flag
FROM stop_dwell AS sd
LEFT JOIN billed_detention AS bd
    ON bd.load_id = sd.load_id
WHERE CAST((((sd.dwell_minutes - 120) / 60.0) * 75.00) - COALESCE(bd.billed_detention_usd, 0) AS DECIMAL(12, 2)) > 0
ORDER BY unbilled_leakage_usd DESC, sd.dwell_minutes DESC;
