-- ============================================================
-- Big3 Construction Company – Phase 2
-- File: 05_triggers.sql
-- Module 5: Triggers (The "Automatic Rule-Enforcer")
-- Authors: Abraham Chan Deng Garang, Munezero Hubert,
--          Ashina Cecilia Wesebebe
-- ============================================================

USE big3_construction;

-- ============================================================
-- GUIDED ACTIVITY: Audit Log for Worker Hourly Rate Changes
-- ============================================================
-- Step 1: Create the audit log table
-- (Drop if exists so re-running the script is safe)

DROP TABLE IF EXISTS worker_rate_audit;

CREATE TABLE worker_rate_audit (
    audit_id        INT AUTO_INCREMENT PRIMARY KEY,
    worker_id       INT            NOT NULL,
    worker_name     VARCHAR(100)   NOT NULL,
    old_hourly_rate DECIMAL(8,2)   NOT NULL,
    new_hourly_rate DECIMAL(8,2)   NOT NULL,
    changed_at      DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    changed_by      VARCHAR(100)   NOT NULL DEFAULT (USER())
);

-- Step 2: Create the AFTER UPDATE trigger on workers
DROP TRIGGER IF EXISTS trg_after_worker_rate_update;

DELIMITER $$

CREATE TRIGGER trg_after_worker_rate_update
AFTER UPDATE ON workers
FOR EACH ROW
BEGIN
    -- Only record a row when the hourly rate actually changed
    IF OLD.hourly_rate <> NEW.hourly_rate THEN
        INSERT INTO worker_rate_audit
            (worker_id, worker_name, old_hourly_rate, new_hourly_rate)
        VALUES
            (OLD.worker_id, OLD.worker_name, OLD.hourly_rate, NEW.hourly_rate);
    END IF;
END$$

DELIMITER ;

-- Test the audit trigger
UPDATE workers SET hourly_rate = 75.00 WHERE worker_id = 3;  -- Harvey Specter raise
SELECT * FROM worker_rate_audit;


-- ============================================================
-- CHALLENGE TASK: BEFORE INSERT Certification Expiry Check
-- ============================================================
-- Business rule: Workers must not be assigned to a project if
-- their OSHA certification has expired.  OSHA (cert_id = 1) is
-- mandatory on every Big3 construction site.
--
-- We need to add an expiry_date column to worker_certifications
-- first so we have something to check against.
-- ============================================================

-- Step 1: Add expiry_date to worker_certifications if not present
ALTER TABLE worker_certifications
    ADD COLUMN IF NOT EXISTS expiry_date DATE NULL
        COMMENT 'NULL means the certification does not expire';

-- Populate some test expiry dates
-- Mike Ross OSHA – expired
UPDATE worker_certifications
SET expiry_date = '2023-12-31'
WHERE worker_id = 1 AND cert_id = 1;

-- Rachel Zane OSHA – still valid
UPDATE worker_certifications
SET expiry_date = '2027-06-30'
WHERE worker_id = 2 AND cert_id = 1;

-- Harvey Specter OSHA – still valid
UPDATE worker_certifications
SET expiry_date = '2026-12-31'
WHERE worker_id = 3 AND cert_id = 1;

-- Tom Hardy OSHA – still valid
UPDATE worker_certifications
SET expiry_date = '2026-09-15'
WHERE worker_id = 4 AND cert_id = 1;

-- Louis Litt OSHA – still valid
UPDATE worker_certifications
SET expiry_date = '2027-03-01'
WHERE worker_id = 5 AND cert_id = 1;

-- Step 2: BEFORE INSERT trigger on project_workers
DROP TRIGGER IF EXISTS trg_before_assign_check_osha;

DELIMITER $$

CREATE TRIGGER trg_before_assign_check_osha
BEFORE INSERT ON project_workers
FOR EACH ROW
BEGIN
    DECLARE v_osha_expiry   DATE;
    DECLARE v_osha_exists   INT DEFAULT 0;

    -- Check if this worker even has an OSHA certification on record
    SELECT COUNT(*), MAX(expiry_date)
    INTO   v_osha_exists, v_osha_expiry
    FROM   worker_certifications
    WHERE  worker_id = NEW.worker_id
      AND  cert_id   = 1;   -- 1 = OSHA

    -- Block if no OSHA cert at all
    IF v_osha_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assignment blocked: Worker does not have a required OSHA certification.';
    END IF;

    -- Block if the OSHA cert is present but has expired
    IF v_osha_expiry IS NOT NULL AND v_osha_expiry < CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Assignment blocked: Worker''s OSHA certification has expired. Please renew before assigning to a project.';
    END IF;

END$$

DELIMITER ;

-- ============================================================
-- TESTING THE CHALLENGE TRIGGER
-- ============================================================

-- Test 1: Should FAIL – Mike Ross (worker_id=1) has expired OSHA
-- (Uncomment to test; will raise an error as expected)
-- INSERT INTO project_workers (project_id, worker_id) VALUES ('P005', 1);

-- Test 2: Should SUCCEED – Rachel Zane (worker_id=2) has valid OSHA
-- and is not yet in P004
INSERT INTO project_workers (project_id, worker_id) VALUES ('P004', 2);
SELECT 'Rachel Zane assigned to P004 successfully.' AS test_result;

-- Verify the row exists
SELECT * FROM project_workers WHERE project_id = 'P004' AND worker_id = 2;
