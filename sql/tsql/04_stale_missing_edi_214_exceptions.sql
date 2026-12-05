-- ============================================================================
-- Strong Tower Consulting | Freight TMS Read-Only SQL Audit Script
-- Audit Template : Stale / Missing ANSI X12 EDI 214 Status Exception Finder
-- SQL Dialect    : Microsoft SQL Server (T-SQL)
-- Lookback       : Last 30 days | Row Cap: 250
-- Safety Posture : Strictly READ-ONLY (SELECT / CTE only, zero DDL/DML writes)
-- Read Protection: WITH (NOLOCK) hints applied; target an AG read replica if available
-- ============================================================================

WITH expected_milestones AS (
    SELECT
        l.load_id,
        l.customer_id,
        c.customer_name,
        s.stop_id,
        s.stop_type,
        s.actual_arrive_ts,
        CASE
            WHEN UPPER(COALESCE(s.stop_type, '')) IN ('PU', 'PICKUP', 'LD', 'LOAD') THEN 'X3'
            ELSE 'X1'
        END AS expected_at7_code
    FROM [dbo].[stops] AS s WITH (NOLOCK)
    INNER JOIN [dbo].[loads] AS l WITH (NOLOCK)
        ON l.load_id = s.load_id
    INNER JOIN [dbo].[customers] AS c WITH (NOLOCK)
        ON c.customer_id = l.customer_id
    WHERE l.load_date >= DATEADD(DAY, -30, CAST(GETDATE() AS DATE))
      AND COALESCE(c.edi_214_enabled, 0) = 1
      AND s.actual_arrive_ts IS NOT NULL
),
latest_edi AS (
    SELECT
        e.load_id,
        e.stop_id,
        UPPER(COALESCE(e.status_code, '')) AS status_code,
        MAX(e.transmitted_ts) AS last_sent_ts,
        MAX(e.ack_997_ts) AS last_997_ts,
        MAX(UPPER(COALESCE(e.transmission_status, ''))) AS last_edi_status
    FROM [dbo].[edi_214_log] AS e WITH (NOLOCK)
    GROUP BY e.load_id, e.stop_id, UPPER(COALESCE(e.status_code, ''))
)
SELECT TOP (250)
    em.load_id,
    em.customer_name,
    em.stop_id,
    em.expected_at7_code,
    em.actual_arrive_ts,
    le.last_sent_ts,
    le.last_997_ts,
    le.last_edi_status,
    CASE
        WHEN le.last_sent_ts IS NOT NULL THEN DATEDIFF(MINUTE, em.actual_arrive_ts, le.last_sent_ts)
        ELSE NULL
    END AS transmission_lag_min,
    CASE
        WHEN le.last_sent_ts IS NULL THEN 'MISSING_214'
        WHEN le.last_edi_status IN ('ERROR', 'REJECTED', 'FAILED') THEN 'REJECTED_OR_ERROR'
        WHEN le.last_997_ts IS NULL AND DATEDIFF(MINUTE, le.last_sent_ts, GETDATE()) >= 240 THEN 'MISSING_997_ACK'
        ELSE 'SLA_LAG_BREACH'
    END AS exception_type
FROM expected_milestones AS em
LEFT JOIN latest_edi AS le
    ON le.load_id = em.load_id
   AND le.stop_id = em.stop_id
   AND le.status_code = em.expected_at7_code
WHERE le.last_sent_ts IS NULL
   OR le.last_edi_status IN ('ERROR', 'REJECTED', 'FAILED')
   OR (le.last_997_ts IS NULL AND DATEDIFF(MINUTE, le.last_sent_ts, GETDATE()) >= 240)
   OR DATEDIFF(MINUTE, em.actual_arrive_ts, le.last_sent_ts) > 60
ORDER BY em.actual_arrive_ts DESC;
