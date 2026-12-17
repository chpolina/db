CREATE OR REPLACE FUNCTION check_inspector_role()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_role VARCHAR;
BEGIN
    SELECT role INTO v_role
    FROM employee
    WHERE employee_id = NEW.employee_id;

    IF v_role IS NULL OR v_role != 'Контролёр ОТК' THEN
        RAISE EXCEPTION 'Проверку может проводить только контролёр ОТК';
    END IF;
	RETURN NEW;
END;
$$;

CREATE TRIGGER trg_check_inspector_role
BEFORE INSERT OR UPDATE ON checkup
FOR EACH ROW
EXECUTE FUNCTION check_inspector_role();



CREATE OR REPLACE FUNCTION check_rework_date()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_checkup_date DATE;
    v_role VARCHAR;
BEGIN
    SELECT checkup_date INTO v_checkup_date
    FROM checkup
    WHERE checkup_id = NEW.checkup_id;

    IF NEW.assigned_date < v_checkup_date THEN
        RAISE EXCEPTION 'Доработка не может быть назначена раньше проверки';
    END IF;

    SELECT role INTO v_role
    FROM employee
    WHERE employee_id = NEW.assigned_by;

    IF v_role IS NULL OR v_role != 'Мастер цеха' THEN
        RAISE EXCEPTION 'Доработку может назначать только мастер цеха';
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_check_rework_date
AFTER INSERT OR UPDATE ON rework
FOR EACH ROW
EXECUTE FUNCTION check_rework_date();



CREATE TABLE rework_audit (
    audit_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    rework_id INTEGER NOT NULL,
    old_status VARCHAR(30) NOT NULL,
    new_status VARCHAR(30) NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE OR REPLACE FUNCTION audit_rework_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.status = 'выполнена' AND NEW.status != 'выполнена' THEN
        RAISE EXCEPTION 'Нельзя изменить статус завершённой доработки';
    END IF;

    IF OLD.status != NEW.status THEN
        INSERT INTO rework_audit (rework_id, old_status, new_status)
        VALUES (NEW.rework_id, OLD.status, NEW.status);
    END IF;
	RETURN NULL;
END;
$$;

CREATE TRIGGER trg_audit_rework_status
AFTER UPDATE ON rework
FOR EACH ROW
EXECUTE FUNCTION audit_rework_status();