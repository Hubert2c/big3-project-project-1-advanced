# Big3 Construction Company — Phase 2: Query Optimizing & Automation

## Team: Chan Deng Garang | Wesebebe | Hubert
## Course: Business Systems Engineering
## Submission Date: February 22, 2026

---

## Project Overview

This phase builds on the normalized 5NF database delivered in Phase 1. Big3 Construction now needs performance optimization, simplified access for different user roles, and automated business processes. We implement Indexes, complex Subqueries, Views, Stored Procedures, Triggers, and Events to meet those requirements.

---

## Repository Structure

```
TeamName_Big3Construction_Phase2/
├── 01_indexes.sql              # Module 1 – Indexes
├── 02_subqueries.sql           # Module 2 – Subqueries & Advanced Joins
├── 03_views.sql                # Module 3 – Views
├── 04_procedures.sql           # Module 4 – Stored Procedures
├── 05_triggers.sql             # Module 5 – Triggers
├── 06_events.sql               # Module 6 – Events
├── contributions.pdf           # Individual contribution form
└── README.md                   # This file
```

---

## How to Run

### Prerequisites
- MySQL Server 8.0 or higher (Events require MySQL 5.1.6+)
- A working `big3_construction` database from Phase 1 (run Phase 1 scripts first)

### Execution Order

```sql
SOURCE 01_indexes.sql;
SOURCE 02_subqueries.sql;
SOURCE 03_views.sql;
SOURCE 04_procedures.sql;
SOURCE 05_triggers.sql;
SOURCE 06_events.sql;
```

---

## Challenge Justifications

### Module 1 – Composite Index Justification

We created `idx_pw_project_worker` on `project_workers (project_id, worker_id)`.

**Column order reasoning:** `project_id` is placed first because our most common dashboard query filters on `project_id` with an equality predicate (`WHERE project_id = 'P001'`). Placing the equality-filtered column first allows MySQL to jump directly to the matching section of the B-tree index. `worker_id` is placed second so that MySQL can resolve the entire query — both filter and projection — from the index alone, without accessing the base table. This is called a **covering index**, and the `EXPLAIN` output confirms it with `Using index` in the `Extra` column. Reversing the order (`worker_id, project_id`) would force a full scan whenever we filter by project alone, completely defeating the purpose.

---

### Module 2 – Challenge Query Justification

We used a two-level nested subquery approach:

1. The inner-most subquery (`counts_per_project`) groups `project_workers` by `project_id` and counts workers, producing one row per project.
2. The middle scalar subquery wraps that with `MAX(worker_count)` to return a single number — the highest worker count across all projects.
3. The outer query's `HAVING` clause compares each project's actual count against that maximum.

This approach **naturally handles ties**: if two projects both have three workers, both will satisfy `HAVING COUNT(...) = 3` and both will appear in the result. A simpler `ORDER BY ... LIMIT 1` approach would silently discard one of the tied projects.

---

### Module 3 – Challenge View Justification

`v_project_financial_summary` uses `LEFT JOIN` (instead of `INNER JOIN`) for both `project_equipment` and `project_supplier_materials`. This is intentional: a project might have no equipment rental or no material deliveries on record yet, and we still want it to appear in the financial summary with a cost of `$0` rather than being omitted entirely. `COALESCE(..., 0)` converts any `NULL` from an unmatched LEFT JOIN into zero so arithmetic stays clean. `SUM(DISTINCT ...)` is used to prevent row duplication caused by the cross-join effect when both `pe` and `psm` tables have multiple rows per project.

---

### Module 4 – Challenge Procedure Justification

`sp_assign_worker_to_project` uses an `OUT` parameter (`p_status_msg`) instead of just raising an error immediately, so the caller can inspect the message and decide how to handle it. The procedure validates three conditions in sequence — project existence, worker existence, duplicate assignment — and sets the `OUT` param before signaling, giving calling applications a machine-readable status they can log or display. The actual insert is wrapped in a `START TRANSACTION / COMMIT` block so that if anything fails mid-execution the database remains consistent.

---

### Module 5 – Challenge Trigger Testing Plan

**Trigger:** `trg_before_assign_check_osha` fires `BEFORE INSERT` on `project_workers`.

**How we verified it works:**

1. We updated `worker_certifications` to set Mike Ross's (worker_id = 1) OSHA expiry to `2023-12-31` (past) and Rachel Zane's (worker_id = 2) to `2027-06-30` (future).
2. We attempted `INSERT INTO project_workers VALUES ('P005', 1)` — MySQL raised `SQLSTATE 45000` with the message *"Assignment blocked: Worker's OSHA certification has expired."* The insert was rejected.
3. We attempted `INSERT INTO project_workers VALUES ('P004', 2)` — the insert succeeded, confirming the trigger only blocks expired certs.
4. We also considered the edge case where a worker has **no** OSHA certification at all: the `v_osha_exists = 0` branch fires and blocks the insert with a distinct message.

---

### Module 6 – Event Justification

The event `evt_archive_completed_projects` runs on the **1st of every month at 02:00 AM** — a low-traffic window that minimizes impact on daytime operations. We wrapped the `INSERT ... SELECT` and `DELETE` inside a single transaction so the two operations are **atomic**: if the server crashes between the insert and delete, the transaction rolls back and no data is lost or duplicated. `INSERT IGNORE` protects against the unlikely scenario where a project row already exists in the archive table (e.g., from a manual test run), preventing a duplicate-key error from aborting the entire event silently.

---

## Team Contribution Statement

| Team Member | Contributions |
|---|---|
| **Abraham Chan Deng Garang** | Module 1 (Indexes) – both simple and composite index; Module 2 (Subqueries) – guided queries and challenge; overall query optimization strategy |
| **Munezero Hubert** | Module 3 (Views) – both guided and challenge view; Module 6 (Events) – archive table design and event logic; README justifications for Modules 3 & 6 |
| **Ashina Cecilia Wesebebe** | Module 4 (Stored Procedures) – both guided and challenge procedure; Module 5 (Triggers) – audit table, audit trigger, certification validation trigger; README justifications for Modules 4 & 5 |

All team members participated in peer review of each other's modules, tested the full script end-to-end together, and collaborated on the README write-up.
