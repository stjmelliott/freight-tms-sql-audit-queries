-- ============================================================================
-- Strong Tower Consulting | Freight TMS Read-Only SQL Audit Script
-- Audit Template : Unbilled Detention & Accessorial Revenue Leakage
-- SQL Dialect    : PostgreSQL
-- Lookback       : Last 30 days | Row Cap: 250
-- Safety Posture : Strictly READ-ONLY (SELECT / CTE only, zero DDL/DML writes)
-- Read Protection: Run on a hot-standby replica using a read-only database role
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
        ROUND(CAST(EXTRACT(EPOCH FROM (s.actual_depart_ts - s.actual_arrive_ts)) / 60.0 AS NUMERIC), 1) AS dwell_minutes
    FROM public.stops AS s
    INNER JOIN public.loads AS l
        ON l.load_id = s.load_id
    INNER JOIN public.customers AS c
        ON c.customer_id = l.customer_id
    WHERE l.load_date >= (CURRENT_DATE - INTERVAL '30 days')
      AND s.actual_arrive_ts IS NOT NULL
      AND s.actual_depart_ts IS NOT NULL
      AND s.actual_depart_ts > s.actual_arrive_ts
      AND ROUND(CAST(EXTRACT(EPOCH FROM (s.actual_depart_ts - s.actual_arrive_ts)) / 60.0 AS NUMERIC), 1) > 120
),
billed_detention AS (
    SELECT
        il.load_id,
        SUM(COALESCE(il.charge_amount, 0)) AS billed_detention_usd,
        COUNT(*) AS detention_line_count
    FROM public.invoice_lines AS il
    WHERE UPPER(COALESCE(il.charge_code, '')) IN ('DET', 'DTL', 'DTU', 'DETENTION', 'LAY', 'WAIT')
    GROUP BY il.load_id
)
SELECT
    sd.load_id,
    sd.load_date,
    sd.customer_name,
    sd.stop_id,
    sd.stop_type,
    sd.dwell_minutes,
    120 AS free_time_minutes,
    CAST((sd.dwell_minutes - 120) / 60.0 AS NUMERIC(12, 2)) AS billable_detention_hrs,
    CAST(((sd.dwell_minutes - 120) / 60.0) * 75.00 AS NUMERIC(12, 2)) AS expected_detention_usd,
    CAST(COALESCE(bd.billed_detention_usd, 0) AS NUMERIC(12, 2)) AS billed_detention_usd,
    CAST((((sd.dwell_minutes - 120) / 60.0) * 75.00) - COALESCE(bd.billed_detention_usd, 0) AS NUMERIC(12, 2)) AS unbilled_leakage_usd,
    CASE
        WHEN COALESCE(bd.detention_line_count, 0) = 0 THEN 'ZERO_DETENTION_BILLED'
        ELSE 'UNDER_BILLED_DETENTION'
    END AS audit_flag
FROM stop_dwell AS sd
LEFT JOIN billed_detention AS bd
    ON bd.load_id = sd.load_id
WHERE CAST((((sd.dwell_minutes - 120) / 60.0) * 75.00) - COALESCE(bd.billed_detention_usd, 0) AS NUMERIC(12, 2)) > 0
ORDER BY unbilled_leakage_usd DESC, sd.dwell_minutes DESC
LIMIT 250;
