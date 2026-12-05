-- ============================================================================
-- Strong Tower Consulting | Freight TMS Read-Only SQL Audit Script
-- Audit Template : Fuel Surcharge Peg-Scale Ceiling & Under-Recovery Audit
-- SQL Dialect    : SAP SQL Anywhere / Sybase ASE
-- Lookback       : Last 30 days | Row Cap: 250
-- Safety Posture : Strictly READ-ONLY (SELECT / CTE only, zero DDL/DML writes)
-- Read Protection: AT ISOLATION READ UNCOMMITTED (ASE); SQL Anywhere uses isolation_level = 0
-- ============================================================================

WITH fsc_eval AS (
    SELECT
        l.load_id,
        l.pickup_date,
        c.customer_name,
        COALESCE(c.fsc_padd_region, 'US_NATIONAL') AS padd_region,
        l.loaded_miles,
        fi.doe_diesel_price,
        COALESCE(c.fsc_base_peg, 1.25) AS base_peg_usd,
        COALESCE(c.fsc_mpg_basis, 6.0) AS mpg_basis,
        COALESCE(inv.fsc_amount, 0) AS billed_fsc_usd,
        CASE WHEN fi.doe_diesel_price > COALESCE(c.fsc_base_peg, 1.25) THEN CAST((fi.doe_diesel_price - COALESCE(c.fsc_base_peg, 1.25)) / NULLIF(COALESCE(c.fsc_mpg_basis, 6.0), 0) AS DECIMAL(12, 4)) ELSE 0.0000 END AS expected_fsc_per_mile,
        CAST(COALESCE(inv.fsc_amount, 0) / NULLIF(l.loaded_miles, 0) AS DECIMAL(12, 4)) AS billed_fsc_per_mile
    FROM dba.loads AS l
    INNER JOIN dba.invoices AS inv
        ON inv.load_id = l.load_id
    INNER JOIN dba.customers AS c
        ON c.customer_id = l.customer_id
    INNER JOIN dba.fuel_index AS fi
        ON l.pickup_date BETWEEN fi.week_start_date AND fi.week_end_date
       AND UPPER(COALESCE(NULLIF(LTRIM(RTRIM(fi.padd_region)), ''), '')) = UPPER(COALESCE(NULLIF(LTRIM(RTRIM(c.fsc_padd_region)), ''), 'US_NATIONAL'))
    WHERE l.pickup_date >= DATEADD(day, -30, GETDATE())
      AND l.loaded_miles > 0
      AND UPPER(COALESCE(NULLIF(LTRIM(RTRIM(inv.status)), ''), '')) NOT IN ('VOID', 'CANCELLED')
)
SELECT TOP 250
    fe.load_id,
    fe.pickup_date,
    fe.customer_name,
    fe.padd_region,
    fe.loaded_miles,
    fe.doe_diesel_price,
    fe.expected_fsc_per_mile,
    fe.billed_fsc_per_mile,
    CAST(fe.expected_fsc_per_mile - fe.billed_fsc_per_mile AS DECIMAL(12, 4)) AS cpm_under_recovery,
    CAST((fe.expected_fsc_per_mile - fe.billed_fsc_per_mile) * fe.loaded_miles AS DECIMAL(12, 2)) AS load_fsc_leakage_usd,
    CASE
        WHEN fe.billed_fsc_usd <= 0 THEN 'ZERO_FSC_BILLED'
        WHEN (fe.expected_fsc_per_mile - fe.billed_fsc_per_mile) >= 0.10 THEN 'PEG_CEILING_OR_STALE_TABLE'
        ELSE 'PARTIAL_FSC_VARIANCE'
    END AS leakage_cause
FROM fsc_eval AS fe
WHERE (fe.expected_fsc_per_mile - fe.billed_fsc_per_mile) >= 0.04
ORDER BY load_fsc_leakage_usd DESC
AT ISOLATION READ UNCOMMITTED;
