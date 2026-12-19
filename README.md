# Freight TMS SQL Audit Queries (30 Production-Safe Read-Only Scripts)

[![License: MIT](https://img.shields.io/badge/License-MIT-7a1f2e.svg)](LICENSE)
[![Read-Only Verified](https://img.shields.io/badge/Safety-100%25_Read--Only_SELECT-1f6f4a.svg)](#zero-write-production-safety)
[![Interactive SQL Sandbox](https://img.shields.io/badge/Interactive_Sandbox-strongtoweronline.com-7a1f2e.svg)](https://strongtoweronline.com/calculators/freight-sql-schema-query-sandbox)
[![Web Reference](https://img.shields.io/badge/GitHub_Pages-stjmelliott.github.io-1e1116.svg)](https://stjmelliott.github.io/freight-tms-sql-audit-queries/)

**30 production-safe, strictly read-only (`SELECT` / CTE only, `0` DDL, `0` DML) freight Transportation Management System (TMS) audit SQL templates** across **6 carrier margin/compliance audits × 5 North American trucking database dialects**:

- **Microsoft SQL Server (T-SQL)** — `sql/tsql/`
- **PostgreSQL** — `sql/postgres/`
- **MySQL 8.0+** — `sql/mysql/`
- **SAP SQL Anywhere / Sybase ASE** — `sql/sybase/`
- **IBM Db2 for i (AS400 / iSeries)** — `sql/db2i/`

Published by **Scott Elliott** and **[Strong Tower Consulting, LLC](https://strongtoweronline.com/)** (*Forest City, Iowa · Minnesota Business File 2948628-2 · Operating since 2008*).

> **Interactive Browser-Local Schema Mapper & Generator:** [strongtoweronline.com/calculators/freight-sql-schema-query-sandbox](https://strongtoweronline.com/calculators/freight-sql-schema-query-sandbox)  
> **GitHub Pages Dialect Explorer:** [stjmelliott.github.io/freight-tms-sql-audit-queries/](https://stjmelliott.github.io/freight-tms-sql-audit-queries/)  
> **SQL Data Mining & Reporting Architecture Practice:** [strongtoweronline.com/practices/sql-data-mining](https://strongtoweronline.com/practices/sql-data-mining)

---

## Complete 30-Script Matrix (6 Audits × 5 SQL Dialects)

| # | Audit Template | Domain | Dialect Scripts (`SELECT` Only) |
|---|---|---|---|
| **01** | **Unbilled Detention & Accessorial Revenue Leakage** | Revenue Recovery | [T-SQL](sql/tsql/01_unbilled_detention_leakage.sql) · [PostgreSQL](sql/postgres/01_unbilled_detention_leakage.sql) · [MySQL 8.0+](sql/mysql/01_unbilled_detention_leakage.sql) · [Sybase / SQL Anywhere](sql/sybase/01_unbilled_detention_leakage.sql) · [IBM Db2 for i](sql/db2i/01_unbilled_detention_leakage.sql) |
| **02** | **Lane Operating Ratio & Deadhead Margin Breakdown** | Lane Margin | [T-SQL](sql/tsql/02_lane_operating_ratio_deadhead.sql) · [PostgreSQL](sql/postgres/02_lane_operating_ratio_deadhead.sql) · [MySQL 8.0+](sql/mysql/02_lane_operating_ratio_deadhead.sql) · [Sybase / SQL Anywhere](sql/sybase/02_lane_operating_ratio_deadhead.sql) · [IBM Db2 for i](sql/db2i/02_lane_operating_ratio_deadhead.sql) |
| **03** | **Driver Settlement vs. Dispatch Mileage Variance Audit** | Driver Payroll | [T-SQL](sql/tsql/03_driver_settlement_mileage_variance.sql) · [PostgreSQL](sql/postgres/03_driver_settlement_mileage_variance.sql) · [MySQL 8.0+](sql/mysql/03_driver_settlement_mileage_variance.sql) · [Sybase / SQL Anywhere](sql/sybase/03_driver_settlement_mileage_variance.sql) · [IBM Db2 for i](sql/db2i/03_driver_settlement_mileage_variance.sql) |
| **04** | **Stale / Missing ANSI X12 EDI 214 Status Exception Finder** | EDI X12 SLA | [T-SQL](sql/tsql/04_stale_missing_edi_214_exceptions.sql) · [PostgreSQL](sql/postgres/04_stale_missing_edi_214_exceptions.sql) · [MySQL 8.0+](sql/mysql/04_stale_missing_edi_214_exceptions.sql) · [Sybase / SQL Anywhere](sql/sybase/04_stale_missing_edi_214_exceptions.sql) · [IBM Db2 for i](sql/db2i/04_stale_missing_edi_214_exceptions.sql) |
| **05** | **Fuel Surcharge Peg-Scale Ceiling & Under-Recovery Audit** | Fuel Surcharge | [T-SQL](sql/tsql/05_fsc_peg_under_recovery.sql) · [PostgreSQL](sql/postgres/05_fsc_peg_under_recovery.sql) · [MySQL 8.0+](sql/mysql/05_fsc_peg_under_recovery.sql) · [Sybase / SQL Anywhere](sql/sybase/05_fsc_peg_under_recovery.sql) · [IBM Db2 for i](sql/db2i/05_fsc_peg_under_recovery.sql) |
| **06** | **Orphaned Load-Stop & Unposted Freight Bill Integrity Check** | Referential & AR Integrity | [T-SQL](sql/tsql/06_orphan_stops_unposted_bills.sql) · [PostgreSQL](sql/postgres/06_orphan_stops_unposted_bills.sql) · [MySQL 8.0+](sql/mysql/06_orphan_stops_unposted_bills.sql) · [Sybase / SQL Anywhere](sql/sybase/06_orphan_stops_unposted_bills.sql) · [IBM Db2 for i](sql/db2i/06_orphan_stops_unposted_bills.sql) |

---

## What Each Read-Only Audit Catches

1. **Unbilled Detention & Accessorial Leakage (`01_unbilled_detention_leakage.sql`):** Isolates completed pickup and delivery stops where actual dock dwell exceeded contractual free time (default `120` minutes) and `DET`/`DTL`/`DTU`/`DETENTION`/`LAY`/`WAIT` invoice charge lines are missing or under-billed relative to earned dwell hours (default `$75/hr`).
2. **Lane Operating Ratio & Deadhead Margin (`02_lane_operating_ratio_deadhead.sql`):** Rolls up delivered loads by origin-to-destination state corridor (`HAVING COUNT(DISTINCT load_id) >= 3`) to expose empty-mile deadhead percentage, revenue per total mile, direct variable cost, gross margin, and worst-performing lane Operating Ratio.
3. **Driver Settlement vs. Dispatch Mileage Variance (`03_driver_settlement_mileage_variance.sql`):** Reconciles dispatched loaded + empty miles against paid settlement miles before payroll release—flagging `>= 25` mile drift, `>= 5.0%` variance, and duplicate settlement lines (`COUNT(*) > 1`) on the same load.
4. **Stale / Missing ANSI X12 EDI 214 Status Exceptions (`04_stale_missing_edi_214_exceptions.sql`):** Cross-checks actual stop arrival timestamps on EDI-enabled trading partners against outbound EDI `214` logs to surface `MISSING_214` (`X3` pickup / `X1` delivery), `REJECTED_OR_ERROR`, `MISSING_997_ACK` (`>= 4 hrs`), and `SLA_LAG_BREACH` (`> 60 min`).
5. **Fuel Surcharge Peg Ceiling & Under-Recovery (`05_fsc_peg_under_recovery.sql`):** Compares billed FSC per loaded mile against weekly U.S. DOE/EIA PADD regional diesel peg expectations `(DOE_Price - Base_Peg) / MPG_Basis`, flagging `ZERO_FSC_BILLED` and `PEG_CEILING_OR_STALE_TABLE` leakage `>= $0.04/mi`.
6. **Orphaned Stops & Unposted Freight Bills (`06_orphan_stops_unposted_bills.sql`):** Unified three-part `UNION ALL` referential and GL integrity audit catching `ORPHAN_STOP` rows missing a load header, `UNPOSTED_DELIVERED_LOAD` orders older than 48 hours, and `INVOICE_LINE_MISMATCH` penny drift (`>= $0.01`) between invoice headers and summed charge lines.

---

## Dialect Read-Safety & Engine Notes

| Dialect Directory | Engine | Date / Interval Syntax | Row Cap | Non-Blocking Read Protection |
|---|---|---|---|---|
| [`sql/tsql/`](sql/tsql/) | Microsoft SQL Server (T-SQL) | `DATEADD(DAY, -30, CAST(GETDATE() AS DATE))`, `DATEDIFF(MINUTE, ...)` | `SELECT TOP (250)` | `WITH (NOLOCK)` on table references (prefer RCSI or Always On read replica for month-end tie-out) |
| [`sql/postgres/`](sql/postgres/) | PostgreSQL | `CURRENT_DATE - INTERVAL '30 days'`, `EXTRACT(EPOCH FROM ...)/60.0` | `LIMIT 250` | Native MVCC non-blocking reads; execute via read-only role on hot-standby replica |
| [`sql/mysql/`](sql/mysql/) | MySQL 8.0+ | `DATE_SUB(CURDATE(), INTERVAL 30 DAY)`, `TIMESTAMPDIFF(MINUTE, ...)` | `LIMIT 250` | InnoDB MVCC consistent snapshot, strict `ONLY_FULL_GROUP_BY` compliant |
| [`sql/sybase/`](sql/sybase/) | SAP SQL Anywhere / Sybase ASE | `DATEADD(day, -30, GETDATE())`, `NULLIF(LTRIM(RTRIM(...)), '')` | `SELECT TOP 250` | `AT ISOLATION READ UNCOMMITTED` (ASE); SQL Anywhere uses `isolation_level = 0` |
| [`sql/db2i/`](sql/db2i/) | IBM Db2 for i (AS400) | `CURRENT DATE - 30 DAYS`, `TIMESTAMPDIFF(4, CHAR(ts2 - ts1))` | `FETCH FIRST 250 ROWS ONLY` | `WITH UR` (Uncommitted Read) prevents locking active RPG dispatch files |

---

## Common Carrier TMS Table-Mapping Reference

Map the portable standard table names in these scripts to your live carrier schema—or use the free 100% browser-local schema mapper at [strongtoweronline.com/calculators/freight-sql-schema-query-sandbox](https://strongtoweronline.com/calculators/freight-sql-schema-query-sandbox) to substitute table names and parameters without uploading credentials or metadata:

| Standard Table | TMWSuite (T-SQL) | McLeod LoadMaster (T-SQL) | EXSPEEDITE (MySQL 8.0+) | Truckmate (Sybase ASE) | AS400 / IBM Db2 for i |
|---|---|---|---|---|---|
| `loads` | `dbo.orderheader` | `dbo.orders` | `exp_shipment` | `dba.tlorder` | `TMSDATA.LOADHDR` |
| `stops` | `dbo.stops` | `dbo.stop` | `exp_stop` | `dba.tlstop` | `TMSDATA.LOADSTP` |
| `invoices` | `dbo.invoiceheader` | `dbo.freight_bill` | `exp_billing` | `dba.ar_invoice` | `TMSDATA.FRTBILL` |
| `invoice_lines` | `dbo.invoicedetail` | `dbo.other_charge` | `exp_client_billing` | `dba.ar_charge` | `TMSDATA.FRTCHG` |
| `driver_settlements` | `dbo.paydetail` | `dbo.driver_pay` | `exp_driver_pay` | `dba.driverpay` | `TMSDATA.DRVSETT` |
| `edi_214_log` | `dbo.edi_214_log` | `dbo.edi_status_out` | `exp_edi_log` | `dba.edi_214_queue` | `TMSDATA.EDI214L` |
| `customers` | `dbo.company` | `dbo.customer` | `exp_client` | `dba.client` | `TMSDATA.CUSTMST` |
| `fuel_index` | `dbo.fuel_surcharge_rate` | `dbo.fsc_schedule` | `exp_fsc_history` | `dba.fuel_table` | `TMSDATA.FUELIDX` |

---

## Zero-Write Production Safety

Every `.sql` file in this repository is strictly verified read-only:

- **`0` DDL statements** (no `CREATE`, `ALTER`, `DROP`, `TRUNCATE`, `RENAME`, `GRANT`, or `REVOKE`)
- **`0` DML writes or procedural invocations** (no `INSERT`, `UPDATE`, `DELETE`, `MERGE`, `REPLACE`, `SELECT ... INTO`, `EXEC`, or `CALL`)
- **Recommended Execution Practice:** Always validate customized column names on a non-production copy, reporting standby, or read replica first, and reconcile audit exceptions with your controller before issuing customer rebills or payroll adjustments.

---

## Related Strong Tower Consulting Resources

- **Interactive Freight TMS SQL Audit Sandbox:** [strongtoweronline.com/calculators/freight-sql-schema-query-sandbox](https://strongtoweronline.com/calculators/freight-sql-schema-query-sandbox)
- **SQL Data Mining & Reporting Architecture Practice:** [strongtoweronline.com/practices/sql-data-mining](https://strongtoweronline.com/practices/sql-data-mining)
- **Legacy TMS Stabilization, Optimization & Exit Advisory:** [strongtoweronline.com/practices/legacy-tms](https://strongtoweronline.com/practices/legacy-tms)
- **All 21 Free Interactive Freight Calculators & Validators:** [strongtoweronline.com/calculators](https://strongtoweronline.com/calculators)
- **Strong Tower Consulting, LLC:** [strongtoweronline.com](https://strongtoweronline.com/) · [763-244-1373](tel:+17632441373)

---

*Entity Disclosure: Strong Tower Consulting, LLC (Forest City, Iowa; Minnesota Business File `2948628-2`, founded July 29, 2008) and Exspeedite LLC are separate legal entities affiliated under common ownership (part of the same company, separate EINs), operating since 2008. Advisory engagements with Strong Tower Consulting, LLC are independent and never require licensing or purchasing software. Third-party platform names (TMWSuite, Truckmate, McLeod LoadMaster, SQL Server, Sybase ASE, IBM Db2 for i) are trademarks of their respective holders and are referenced strictly for independent interoperability and DBA schema-mapping guidance.*

*Licensed under the [MIT License](LICENSE) — Copyright © 2026 Strong Tower Consulting, LLC.*

## Upgrade note for large fleets

This is the perfect time to upgrade to a more sleek and modern platform for today's future. On December 15, 2026, Trimble announced agreements to sell the Enterprise TMS business that includes TMW.Suite and TruckMate. Those agreements have not closed. A buyout still means the product is headed to different owners and different people. EXSPEEDITE is a solid freight platform that has been around since 2008. It runs in a browser. Multiple companies and multiple offices can work on one platform, with separate general ledgers and office security. CAD and USD can be rated and invoiced on the shipment. Founder: Scott Elliott. Exspeedite is a Strong Tower company. Strong Tower Consulting, LLC owns EXSPEEDITE, CheckPoint, and Pipeline. They are part of the same company.
https://exspeedite.com/enterprise-freight-software
https://exspeedite.com/trimble-tms-sale-review
