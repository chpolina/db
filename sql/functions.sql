-- расчет длительности доработки в днях
CREATE OR REPLACE FUNCTION calculate_rework_duration(p_assigned_date DATE, p_completed_date DATE)
RETURNS INTEGER
LANGUAGE sql
AS $$
    SELECT p_completed_date - p_assigned_date;
$$;

SELECT calculate_rework_duration('2026-10-01', '2026-10-04');


-- получение проверок за указанный период
CREATE OR REPLACE FUNCTION get_checkups_by_period(p_date_from DATE, p_date_to DATE)
RETURNS TABLE (checkup_id INTEGER, checkup_date DATE, decision VARCHAR)
LANGUAGE sql
AS $$
    SELECT c.checkup_id, c.checkup_date, c.decision
    FROM checkup c
    WHERE c.checkup_date BETWEEN p_date_from AND p_date_to
    ORDER BY c.checkup_date, c.checkup_id;
$$;

SELECT * FROM get_checkups_by_period('2026-10-01', '2026-10-31');


-- функция, которая завершает доработку, устанавливает дату завершения и статус
CREATE OR REPLACE FUNCTION complete_rework(p_rework_id INTEGER, p_completed_date DATE)
RETURNS TEXT
LANGUAGE plpgsql
AS $$
DECLARE
    v_assigned_date DATE;
    v_status VARCHAR;
BEGIN
    SELECT assigned_date, status
    INTO v_assigned_date, v_status
    FROM rework
    WHERE rework_id = p_rework_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Доработка не найдена';
    END IF;

    IF v_status = 'выполнена' THEN
        RAISE EXCEPTION 'Доработка уже завершена';
    END IF;

    IF p_completed_date IS NULL OR p_completed_date < v_assigned_date THEN
        RAISE EXCEPTION 'Некорректная дата завершения';
    END IF;

    UPDATE rework
    SET status = 'выполнена', completed_date = p_completed_date
    WHERE rework_id = p_rework_id;
	RETURN 'Доработка успешно завершена';
END;
$$;