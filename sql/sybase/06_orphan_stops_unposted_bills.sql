-- ============================================================================
-- Strong Tower Consulting | Freight TMS Read-Only SQL Audit Script
-- Audit Template : Orphaned Load-Stop & Unposted Freight Bill Integrity Check
-- SQL Dialect    : SAP SQL Anywhere / Sybase ASE
-- Lookback       : Last 30 days | Row Cap: 250
-- Safety Posture : Strictly READ-ONLY (SELECT / CTE only, zero DDL/DML writes)
-- Read Protection: AT ISOLATION READ UNCOMMITTED (ASE); SQL Anywhere uses isolation_level = 0
-- ============================================================================

WITH orphan_stops AS (
    SELECT
        2 AS severity_rank,
        'HIGH' AS severity,
        'ORPHAN_STOP' AS audit_category,
        s.stop_id AS record_id,
        s.load_id,
        s.actual_arrive_ts AS event_date,
        CAST(0 AS DECIMAL(12, 2)) AS variance_amount_usd,
        'Stop references missing load header (broken referential integrity)' AS diagnostic_note
    FROM dba.stops AS s
    LEFT JOIN dba.loads AS l
        ON l.load_id = s.load_id
    WHERE l.load_id IS NULL
),
unposted_delivered_loads AS (
    SELECT
        2 AS severity_rank,
        'HIGH' AS severity,
        'UNPOSTED_DELIVERED_LOAD' AS audit_category,
        l.load_id AS record_id,
        l.load_id,
        l.delivered_ts AS event_date,
        CAST(COALESCE(inv.total_amount, l.quoted_revenue, 0) AS DECIMAL(12, 2)) AS variance_amount_usd,
        'Delivered over 48 hrs ago with missing or unposted freight bill' AS diagnostic_note
    FROM dba.loads AS l
    LEFT JOIN dba.invoices AS inv
        ON inv.load_id = l.load_id
       AND UPPER(COALESCE(NULLIF(LTRIM(RTRIM(inv.status)), ''), '')) NOT IN ('VOID', 'CANCELLED')
    WHERE l.load_date >= DATEADD(day, -30, GETDATE())
      AND UPPER(COALESCE(NULLIF(LTRIM(RTRIM(l.status)), ''), '')) IN ('DELIVERED', 'COMPLETED')
      AND l.delivered_ts <= DATEADD(hour, -48, GETDATE())
      AND (inv.invoice_id IS NULL OR UPPER(COALESCE(NULLIF(LTRIM(RTRIM(inv.gl_post_status)), ''), '')) NOT IN ('POSTED', 'PAID'))
),
invoice_line_totals AS (
    SELECT
        il.invoice_id,
        SUM(COALESCE(il.charge_amount, 0)) AS line_sum_usd
    FROM dba.invoice_lines AS il
    GROUP BY il.invoice_id
),
invoice_header_mismatch AS (
    SELECT
        1 AS severity_rank,
        'CRITICAL' AS severity,
        'INVOICE_LINE_MISMATCH' AS audit_category,
        inv.invoice_id AS record_id,
        inv.load_id,
        inv.invoice_date AS event_date,
        CAST(ABS(COALESCE(inv.total_amount, 0) - COALESCE(ilt.line_sum_usd, 0)) AS DECIMAL(12, 2)) AS variance_amount_usd,
        'Invoice header total disagrees with summed charge detail lines' AS diagnostic_note
    FROM dba.invoices AS inv
    LEFT JOIN invoice_line_totals AS ilt
        ON ilt.invoice_id = inv.invoice_id
    WHERE inv.invoice_date >= DATEADD(day, -30, GETDATE())
      AND UPPER(COALESCE(NULLIF(LTRIM(RTRIM(inv.status)), ''), '')) NOT IN ('VOID', 'CANCELLED')
      AND ABS(COALESCE(inv.total_amount, 0) - COALESCE(ilt.line_sum_usd, 0)) >= 0.01
),
combined_exceptions AS (
    SELECT severity_rank, severity, audit_category, record_id, load_id, event_date, variance_amount_usd, diagnostic_note FROM orphan_stops
    UNION ALL
    SELECT severity_rank, severity, audit_category, record_id, load_id, event_date, variance_amount_usd, diagnostic_note FROM unposted_delivered_loads
    UNION ALL
    SELECT severity_rank, severity, audit_category, record_id, load_id, event_date, variance_amount_usd, diagnostic_note FROM invoice_header_mismatch
)
SELECT TOP 250
    severity,
    audit_category,
    record_id,
    load_id,
    event_date,
    variance_amount_usd,
    diagnostic_note
FROM combined_exceptions
ORDER BY severity_rank ASC, variance_amount_usd DESC
AT ISOLATION READ UNCOMMITTED;
