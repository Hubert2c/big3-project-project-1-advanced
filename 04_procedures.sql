-- ============================================================
-- Big3 Construction Company – Phase 2
-- File: 04_procedures.sql
-- Module 4: Stored Procedures (The "One-Click" Tasks)
-- Authors: Abraham Chan Deng Garang, Munezero Hubert,
--          Ashina Cecilia Wesebebe
-- ============================================================

USE big3_construction;

DELIMITER $$

-- ============================================================
-- GUIDED ACTIVITY: sp_add_worker_with_skill
-- Adds a new worker to the workers table and immediately
-- links them to an existing skill in a single transaction.
-- If the skill does not exist the whole operation is rolled back.
-- ============================================================

DROP PROCEDURE IF EXISTS sp_add_worker_with_skill$$

CREATE PROCEDURE sp_add_worker_with_skill(
    IN  p_worker_name  VARCHAR(100),
    IN  p_hourly_rate  DECIMAL(8,2),
    IN  p_skill_id     INT
)
BEGIN
    DECLARE v_skill_exists INT DEFAULT 0;
    DECLARE v_new_worker_id INT;

    -- Validate that the skill exists
    SELECT COUNT(*) INTO v_skill_exists
    FROM skills
    WHERE skill_id = p_skill_id;

    IF v_skill_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: The provided skill_id does not exist in the skills table.';
    END IF;

    -- Everything looks good; run inside a transaction for safety
    START TRANSACTION;

        INSERT INTO workers (worker_name, hourly_rate)
        VALUES (p_worker_name, p_hourly_rate);

        SET v_new_worker_id = LAST_INSERT_ID();

        INSERT INTO worker_skills (worker_id, skill_id)
        VALUES (v_new_worker_id, p_skill_id);

    COMMIT;

    -- Return the newly created worker row so the caller can confirm
    SELECT v_new_worker_id AS new_worker_id,
           p_worker_name   AS worker_name,
           p_hourly_rate   AS hourly_rate,
           p_skill_id      AS skill_id;

END$$


-- ============================================================
-- CHALLENGE TASK: sp_assign_worker_to_project
-- Assigns an existing worker to an existing project.
-- Uses IN parameters for the IDs and an OUT parameter to
-- communicate back a status message to the caller.
--
-- Business rules enforced:
--   1. The project_id must exist.
--   2. The worker_id must exist.
--   3. The worker must not already be assigned to that project.
--   4. On success, the assignment is inserted and the OUT
--      param is set to a confirmation message.
-- ============================================================

DROP PROCEDURE IF EXISTS sp_assign_worker_to_project$$

CREATE PROCEDURE sp_assign_worker_to_project(
    IN  p_project_id   CHAR(4),
    IN  p_worker_id    INT,
    OUT p_status_msg   VARCHAR(255)
)
BEGIN
    DECLARE v_project_exists    INT DEFAULT 0;
    DECLARE v_worker_exists     INT DEFAULT 0;
    DECLARE v_already_assigned  INT DEFAULT 0;

    -- Rule 1: Check the project exists
    SELECT COUNT(*) INTO v_project_exists
    FROM projects
    WHERE project_id = p_project_id;

    IF v_project_exists = 0 THEN
        SET p_status_msg = CONCAT('ERROR: Project "', p_project_id, '" does not exist.');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Project not found.';
    END IF;

    -- Rule 2: Check the worker exists
    SELECT COUNT(*) INTO v_worker_exists
    FROM workers
    WHERE worker_id = p_worker_id;

    IF v_worker_exists = 0 THEN
        SET p_status_msg = CONCAT('ERROR: Worker ID ', p_worker_id, ' does not exist.');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Worker not found.';
    END IF;

    -- Rule 3: Check for duplicate assignment
    SELECT COUNT(*) INTO v_already_assigned
    FROM project_workers
    WHERE project_id = p_project_id
      AND worker_id  = p_worker_id;

    IF v_already_assigned > 0 THEN
        SET p_status_msg = CONCAT('ERROR: Worker ID ', p_worker_id,
                                  ' is already assigned to project "', p_project_id, '".');
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Duplicate assignment.';
    END IF;

    -- Rule 4: All checks passed – insert the assignment
    START TRANSACTION;
        INSERT INTO project_workers (project_id, worker_id)
        VALUES (p_project_id, p_worker_id);
    COMMIT;

    SET p_status_msg = CONCAT('SUCCESS: Worker ID ', p_worker_id,
                              ' has been assigned to project "', p_project_id, '".');
END$$

DELIMITER ;

-- ============================================================
-- TEST CALLS
-- ============================================================

-- Test guided procedure: add a new worker with skill 1 (Carpentry)
CALL sp_add_worker_with_skill('Jane Doe', 52.00, 1);

-- Test challenge procedure with valid inputs
CALL sp_assign_worker_to_project('P003', 3, @result);
SELECT @result AS status_message;

-- Test challenge procedure – duplicate (should error)
-- CALL sp_assign_worker_to_project('P001', 1, @result);
-- SELECT @result AS status_message;

-- Test challenge procedure – bad project (should error)
-- CALL sp_assign_worker_to_project('P999', 1, @result);
-- SELECT @result AS status_message;
