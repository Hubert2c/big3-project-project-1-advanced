-- ============================================================
-- Big3 Construction Company – Phase 2
-- File: 02_subqueries.sql
-- Module 2: Subqueries & Advanced Joins (The "Complex Questions")
-- Authors: Abraham Chan Deng Garang, Munezero Hubert,
--          Ashina Cecilia Wesebebe
-- ============================================================

USE big3_construction;

-- ============================================================
-- GUIDED ACTIVITY – Part A
-- Find all workers who are assigned to at least one project
-- located in 'Boston' using a subquery (IN).
-- ============================================================

SELECT w.worker_id, w.worker_name, w.hourly_rate
FROM workers w
WHERE w.worker_id IN (
    SELECT pw.worker_id
    FROM project_workers pw
    JOIN projects p ON pw.project_id = p.project_id
    WHERE p.site_city = 'Boston'
);

-- ============================================================
-- GUIDED ACTIVITY – Part B
-- Same query rewritten using EXISTS for comparison.
-- Both return the same result; EXISTS stops as soon as a
-- match is found, which can be more efficient on large tables.
-- ============================================================

SELECT w.worker_id, w.worker_name, w.hourly_rate
FROM workers w
WHERE EXISTS (
    SELECT 1
    FROM project_workers pw
    JOIN projects p ON pw.project_id = p.project_id
    WHERE pw.worker_id = w.worker_id
      AND p.site_city  = 'Boston'
);

-- ============================================================
-- CHALLENGE TASK
-- Find the project(s) with the MOST workers assigned to it.
-- Must handle ties (more than one project with the same max
-- worker count) and display the actual worker count.
-- ============================================================

-- Step 1: Count workers per project
-- Step 2: Find the maximum of those counts (scalar subquery)
-- Step 3: Return all projects whose count equals that maximum

SELECT
    p.project_id,
    p.project_name,
    p.project_type,
    p.site_city,
    COUNT(pw.worker_id) AS worker_count
FROM projects p
JOIN project_workers pw ON p.project_id = pw.project_id
GROUP BY p.project_id, p.project_name, p.project_type, p.site_city
HAVING COUNT(pw.worker_id) = (
    -- Scalar subquery: the single highest worker count across all projects
    SELECT MAX(worker_count)
    FROM (
        SELECT COUNT(worker_id) AS worker_count
        FROM project_workers
        GROUP BY project_id
    ) AS counts_per_project
)
ORDER BY p.project_id;
