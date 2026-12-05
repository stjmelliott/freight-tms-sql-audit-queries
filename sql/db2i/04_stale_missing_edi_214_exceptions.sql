-- ============================================================================
-- Strong Tower Consulting | Freight TMS Read-Only SQL Audit Script
-- Audit Template : Stale / Missing ANSI X12 EDI 214 Status Exception Finder
-- SQL Dialect    : IBM Db2 for i (AS400)
-- Lookback       : Last 30 days | Row Cap: 250
-- Safety Posture : Strictly READ-ONLY (SELECT / CTE only, zero DDL/DML writes)
-- Read Protection: WITH UR (Uncommitted Read) prevents locking active RPG dispatch files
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
    FROM TMSDATA.STOPS AS s
    INNER JOIN TMSDATA.LOADS AS l
        ON l.load_id = s.load_id
    INNER JOIN TMSDATA.CUSTOMERS AS c
        ON c.customer_id = l.customer_id
    WHERE l.load_date >= (CURRENT DATE - 30 DAYS)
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
    FROM TMSDATA.EDI_214_LOG AS e
    GROUP BY e.load_id, e.stop_id, UPPER(COALESCE(e.status_code, ''))
)
SELECT
    em.load_id,
    em.customer_name,
    em.stop_id,
    em.expected_at7_code,
    em.actual_arrive_ts,
    le.last_sent_ts,
    le.last_997_ts,
    le.last_edi_status,
    CASE
        WHEN le.last_sent_ts IS NOT NULL THEN TIMESTAMPDIFF(4, CHAR(le.last_sent_ts - em.actual_arrive_ts))
        ELSE NULL
    END AS transmission_lag_min,
    CASE
        WHEN le.last_sent_ts IS NULL THEN 'MISSING_214'
        WHEN le.last_edi_status IN ('ERROR', 'REJECTED', 'FAILED') THEN 'REJECTED_OR_ERROR'
        WHEN le.last_997_ts IS NULL AND TIMESTAMPDIFF(4, CHAR(CURRENT TIMESTAMP - le.last_sent_ts)) >= 240 THEN 'MISSING_997_ACK'
        ELSE 'SLA_LAG_BREACH'
    END AS exception_type
FROM expected_milestones AS em
LEFT JOIN latest_edi AS le
    ON le.load_id = em.load_id
   AND le.stop_id = em.stop_id
   AND le.status_code = em.expected_at7_code
WHERE le.last_sent_ts IS NULL
   OR le.last_edi_status IN ('ERROR', 'REJECTED', 'FAILED')
   OR (le.last_997_ts IS NULL AND TIMESTAMPDIFF(4, CHAR(CURRENT TIMESTAMP - le.last_sent_ts)) >= 240)
   OR TIMESTAMPDIFF(4, CHAR(le.last_sent_ts - em.actual_arrive_ts)) > 60
ORDER BY em.actual_arrive_ts DESC
FETCH FIRST 250 ROWS ONLY
WITH UR;
