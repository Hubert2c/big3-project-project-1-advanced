-- ============================================================
-- Big3 Construction Company – Phase 2
-- File: 03_views.sql
-- Module 3: Views (The "Simple & Secure" Reports)
-- Authors: Abraham Chan Deng Garang, Munezero Hubert,
--          Ashina Cecilia Wesebebe
-- ============================================================

USE big3_construction;

-- ============================================================
-- GUIDED ACTIVITY: v_project_worker_assignments
-- A flat, readable view that shows which workers are assigned
-- to which projects, along with key details from both tables.
-- Non-technical staff can query this view without needing to
-- know the underlying join logic.
-- ============================================================

DROP VIEW IF EXISTS v_project_worker_assignments;

CREATE VIEW v_project_worker_assignments AS
SELECT
    p.project_id,
    p.project_name,
    p.project_type,
    p.site_city,
    p.site_state,
    p.start_date,
    p.end_date,
    w.worker_id,
    w.worker_name,
    w.hourly_rate,
    s.supervisor_name
FROM projects       p
JOIN project_workers pw ON p.project_id   = pw.project_id
JOIN workers         w  ON pw.worker_id    = w.worker_id
JOIN supervisors     s  ON p.supervisor_id = s.supervisor_id;

-- Test the guided view
SELECT * FROM v_project_worker_assignments
ORDER BY project_id, worker_name;


-- ============================================================
-- CHALLENGE TASK: v_project_financial_summary
-- A financial roll-up view for management that shows, per
-- project: total equipment rental cost, total material cost,
-- and a grand total budget estimate.
-- Uses LEFT JOINs so projects with no equipment or no
-- materials still appear in the results (with 0 cost).
-- ============================================================

DROP VIEW IF EXISTS v_project_financial_summary;

CREATE VIEW v_project_financial_summary AS
SELECT
    p.project_id,
    p.project_name,
    p.project_type,
    c.client_name,
    s.supervisor_name,
    p.start_date,
    p.end_date,

    -- Total equipment rental cost for the project
    COALESCE(SUM(DISTINCT pe.rental_cost), 0)       AS total_equipment_cost,

    -- Total material unit cost for the project
    COALESCE(SUM(DISTINCT psm.unit_cost), 0)        AS total_material_cost,

    -- Grand total: equipment + materials
    COALESCE(SUM(DISTINCT pe.rental_cost), 0)
    + COALESCE(SUM(DISTINCT psm.unit_cost), 0)      AS total_estimated_budget

FROM projects p
JOIN clients     c ON p.client_id     = c.client_id
JOIN supervisors s ON p.supervisor_id = s.supervisor_id
LEFT JOIN project_equipment          pe  ON p.project_id = pe.project_id
LEFT JOIN project_supplier_materials psm ON p.project_id = psm.project_id
GROUP BY
    p.project_id,
    p.project_name,
    p.project_type,
    c.client_name,
    s.supervisor_name,
    p.start_date,
    p.end_date;

-- Test the challenge view
SELECT * FROM v_project_financial_summary
ORDER BY total_estimated_budget DESC;
