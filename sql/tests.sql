UPDATE checkup
SET employee_id = 3
WHERE checkup_id = 1;

SELECT checkup_id, employee_id
FROM checkup
WHERE checkup_id = 1;

UPDATE checkup
SET employee_id = 16
WHERE checkup_id = 1;

SELECT checkup_id, employee_id
FROM checkup
WHERE checkup_id = 1;


UPDATE rework
SET assigned_date = '2026-10-04'
WHERE rework_id = 1;

SELECT rework_id, assigned_date
FROM rework
WHERE rework_id = 1;

UPDATE rework
SET assigned_date = '2026-10-02'
WHERE rework_id = 1;

SELECT rework_id, assigned_date
FROM rework
WHERE rework_id = 1;


UPDATE rework
SET status = 'выполнена', completed_date = '2026-10-05'
WHERE rework_id = 1;

SELECT *
FROM rework_audit
WHERE rework_id = 1;

UPDATE rework
SET status = 'в процессе', completed_date = NULL
WHERE rework_id = 1;

SELECT *
FROM rework_audit
WHERE rework_id = 1;