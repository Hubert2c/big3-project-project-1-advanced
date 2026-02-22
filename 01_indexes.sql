-- ============================================================
-- Big3 Construction Company – Phase 2
-- File: 01_indexes.sql
-- Module 1: Indexes (The "Need for Speed")
-- Authors: Abraham Chan Deng Garang, Munezero Hubert,
--          Ashina Cecilia Wesebebe
-- ============================================================

USE big3_construction;

-- ============================================================
-- GUIDED ACTIVITY: Simple Index on projects.project_type
-- ============================================================
-- Client Request: Queries that filter by project_type are slow.
-- We need to speed up lookups on this column.

-- STEP 1: EXPLAIN BEFORE adding the index (no index yet)
-- This shows MySQL doing a full table scan (type = ALL)
EXPLAIN SELECT *
FROM projects
WHERE project_type = 'Commercial';

-- STEP 2: Create a simple index on project_type
CREATE INDEX idx_projects_project_type
    ON projects (project_type);

-- STEP 3: EXPLAIN AFTER adding the index
-- Now MySQL should use the index (type = ref or range)
EXPLAIN SELECT *
FROM projects
WHERE project_type = 'Commercial';

-- Quick functional test
SELECT project_id, project_name, project_type, site_city
FROM projects
WHERE project_type = 'Commercial';


-- ============================================================
-- CHALLENGE TASK: Composite Index for Worker Assignment Lookup
-- ============================================================
-- Client Request: The dashboard frequently runs a query that
-- checks which workers are assigned to a specific project,
-- filtering on project_id and then looking up the worker_id.
-- We need a composite index to cover this access pattern.

-- STEP 1: EXPLAIN BEFORE the composite index
EXPLAIN SELECT project_id, worker_id
FROM project_workers
WHERE project_id = 'P001';

-- STEP 2: Create the composite index
-- Column order rationale: project_id is the equality filter
-- (high selectivity for our lookups) and worker_id is the
-- secondary lookup – MySQL can satisfy this query entirely
-- from the index without touching the base table (covering index).
CREATE INDEX idx_pw_project_worker
    ON project_workers (project_id, worker_id);

-- STEP 3: EXPLAIN AFTER – should show "Using index" (covering index)
EXPLAIN SELECT project_id, worker_id
FROM project_workers
WHERE project_id = 'P001';

-- Functional test
SELECT pw.project_id, p.project_name, w.worker_name
FROM project_workers pw
JOIN projects p ON pw.project_id = p.project_id
JOIN workers  w ON pw.worker_id  = w.worker_id
WHERE pw.project_id = 'P001';
