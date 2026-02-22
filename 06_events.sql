-- ============================================================
-- Big3 Construction Company – Phase 2
-- File: 06_events.sql
-- Module 6: Events (The "Scheduled Maintenance")
-- Authors: Abraham Chan Deng Garang, Munezero Hubert,
--          Ashina Cecilia Wesebebe
-- ============================================================

USE big3_construction;

-- Enable the MySQL Event Scheduler (requires SUPER privilege)
SET GLOBAL event_scheduler = ON;

-- ============================================================
-- GUIDED ACTIVITY + CHALLENGE TASK
-- Archive projects whose end_date has passed into a separate
-- archive table, then delete them from the live projects table.
-- This runs automatically every month.
-- ============================================================

-- Step 1: Create the archive table (mirrors the projects table)
DROP TABLE IF EXISTS archived_projects;

CREATE TABLE archived_projects (
    project_id      CHAR(4)         NOT NULL,
    project_name    VARCHAR(100)    NOT NULL,
    project_type    VARCHAR(50)     NOT NULL,
    start_date      DATE            NOT NULL,
    end_date        DATE            NOT NULL,
    site_address    VARCHAR(150)    NOT NULL,
    site_city       VARCHAR(100)    NOT NULL,
    site_state      CHAR(2)         NOT NULL,
    client_id       INT             NOT NULL,
    supervisor_id   INT             NOT NULL,
    archived_at     DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (project_id)
) COMMENT = 'Holds projects that have been completed and archived from the live table.';

-- Step 2: Create the scheduled event
-- Runs on the 1st of every month at 02:00 AM.
-- Uses a transaction so the INSERT and DELETE are atomic –
-- if either fails, neither change is committed.

DROP EVENT IF EXISTS evt_archive_completed_projects;

CREATE EVENT evt_archive_completed_projects
ON SCHEDULE EVERY 1 MONTH
    STARTS '2026-03-01 02:00:00'
DO
BEGIN
    -- Atomic archive + purge inside a transaction
    START TRANSACTION;

        -- Copy completed projects into the archive table.
        -- INSERT IGNORE avoids duplicate-key errors if a project
        -- somehow made it into the archive table already.
        INSERT IGNORE INTO archived_projects
            (project_id, project_name, project_type,
             start_date, end_date,
             site_address, site_city, site_state,
             client_id, supervisor_id)
        SELECT
             project_id, project_name, project_type,
             start_date, end_date,
             site_address, site_city, site_state,
             client_id, supervisor_id
        FROM projects
        WHERE end_date < CURDATE();

        -- Remove the same rows from the live projects table
        -- (child rows in project_workers, project_equipment,
        --  and project_supplier_materials should be handled by
        --  ON DELETE CASCADE on those foreign keys, or cleaned
        --  up in a separate maintenance step.)
        DELETE FROM projects
        WHERE end_date < CURDATE();

    COMMIT;
END;

-- ============================================================
-- MANUAL TEST: Simulate what the event would do right now
-- ============================================================
-- Run manually to verify logic without waiting for the schedule.

-- Preview which projects would be archived
SELECT project_id, project_name, end_date
FROM projects
WHERE end_date < CURDATE()
ORDER BY end_date;

-- (Optional) Manually invoke the archive logic for testing:
-- START TRANSACTION;
--     INSERT IGNORE INTO archived_projects
--         (project_id, project_name, project_type,
--          start_date, end_date,
--          site_address, site_city, site_state,
--          client_id, supervisor_id)
--     SELECT project_id, project_name, project_type,
--            start_date, end_date,
--            site_address, site_city, site_state,
--            client_id, supervisor_id
--     FROM projects
--     WHERE end_date < CURDATE();
--
--     DELETE FROM projects WHERE end_date < CURDATE();
-- COMMIT;
--
-- SELECT * FROM archived_projects;
