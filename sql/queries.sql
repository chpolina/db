-- 10 последних проверок, в результате которых было выявлено несоответствие требованиям качества
SELECT checkup_id, checkup_date, decision
FROM checkup
WHERE decision = 'не соответствует'
ORDER BY checkup_date DESC, checkup_id DESC
LIMIT 10;

-- результаты проверок партий продукции с указанием номера партии, наименования продукции, этапа, даты и результата проверки
SELECT c.checkup_id, pb.batch_number, p.name AS product_name,
ps.name AS step_name, c.checkup_date, c.decision
FROM checkup c
INNER JOIN product_batch pb ON c.product_batch_id = pb.product_batch_id
INNER JOIN product p ON pb.product_id = p.product_id
INNER JOIN process_step ps ON c.process_step_id = ps.process_step_id
ORDER BY c.checkup_date, c.checkup_id;

-- дефекты, которые были обнаружены при входном контроле материалов
SELECT c.checkup_id, s.name AS supplier_name, m.name AS material_name, d.name AS defect_name,
cd.defect_quantity
FROM checkup c
INNER JOIN material_batch mb ON c.material_batch_id = mb.material_batch_id
INNER JOIN supplier s ON mb.supplier_id = s.supplier_id
INNER JOIN material m ON mb.material_id = m.material_id
INNER JOIN checkup_defect cd ON c.checkup_id = cd.checkup_id
INNER JOIN defect d ON cd.defect_id = d.defect_id
ORDER BY c.checkup_id, d.defect_id;

-- партии продукции, которые еще не проходили проверку качества
SELECT pb.batch_number, p.name AS product_name, pb.quantity
FROM product_batch pb
INNER JOIN product p ON pb.product_id = p.product_id
LEFT JOIN checkup c ON pb.product_batch_id = c.product_batch_id
WHERE c.checkup_id IS NULL
ORDER BY pb.batch_number;

-- виды дефектов, которые выявляются в наибольшем количестве
SELECT d.name AS defect_name, SUM(cd.defect_quantity) AS total_quantity
FROM defect d
INNER JOIN checkup_defect cd ON d.defect_id = cd.defect_id
GROUP BY d.defect_id, d.name
HAVING SUM(cd.defect_quantity) > 30
ORDER BY total_quantity DESC, d.name;

-- поставщики, у которых регулярно выявляются несоответствия при проверке поставленных материалов
SELECT s.name AS supplier_name, COUNT(c.checkup_id) AS failed_checks
FROM supplier s
INNER JOIN material_batch mb ON s.supplier_id = mb.supplier_id
INNER JOIN checkup c ON mb.material_batch_id = c.material_batch_id
WHERE c.decision = 'не соответствует'
GROUP BY s.supplier_id, s.name
HAVING COUNT(c.checkup_id) >= 3
ORDER BY failed_checks DESC, s.name;

-- скалярный подзапрос, партии продукций, у которых количество изделий выше среднего по всем партиям
SELECT batch_number, quantity
FROM product_batch
WHERE quantity > (SELECT AVG(quantity) FROM product_batch)
ORDER BY quantity DESC, batch_number;

-- партии продукций, в которых хотя бы раз был обнаружен критический дефект, подзапрос EXISTS
SELECT pb.batch_number, p.name AS product_name
FROM product_batch pb
INNER JOIN product p ON pb.product_id = p.product_id
WHERE EXISTS (
    SELECT 1
    FROM checkup c
    INNER JOIN checkup_defect cd ON c.checkup_id = cd.checkup_id
    INNER JOIN defect d ON cd.defect_id = d.defect_id
    WHERE c.product_batch_id = pb.product_batch_id AND d.severity = 'критическая'
)
ORDER BY pb.batch_number;

-- доля отрицательных проверок по этапам
WITH step_statistics AS (
    SELECT ps.process_step_id, ps.name AS step_name, COUNT(c.checkup_id) AS total_checks,
    SUM(CASE WHEN c.decision = 'не соответствует' THEN 1 ELSE 0 END) AS failed_checks
    FROM process_step ps
    INNER JOIN checkup c ON ps.process_step_id = c.process_step_id
    GROUP BY ps.process_step_id, ps.name
)
SELECT step_name, total_checks, failed_checks, ROUND(100.0 * failed_checks / total_checks, 2) AS failed_percent
FROM step_statistics
ORDER BY failed_percent DESC, process_step_id;

-- рейтинг видов дефектов по суммарному количеству
SELECT d.name AS defect_name, SUM(cd.defect_quantity) AS total_quantity,
RANK() OVER (ORDER BY SUM(cd.defect_quantity) DESC) AS defect_rank
FROM defect d
INNER JOIN checkup_defect cd ON d.defect_id = cd.defect_id
GROUP BY d.defect_id, d.name
ORDER BY defect_rank, d.name;

-- партии продукции и материалов с отрицательными проверками
SELECT 'Продукция' AS object_type, product_batch_id AS batch_id
FROM checkup
WHERE product_batch_id IS NOT NULL AND decision = 'не соответствует'

UNION

SELECT 'Материал' AS object_type, material_batch_id AS batch_id
FROM checkup
WHERE material_batch_id IS NOT NULL AND decision = 'не соответствует'

ORDER BY object_type, batch_id;

-- журнал проверок с указанием вида контроля
SELECT c.checkup_id, c.checkup_date,
CASE
    WHEN c.material_batch_id IS NOT NULL THEN 'Входной контроль'
    WHEN ps.is_final = TRUE THEN 'Итоговый контроль'
    ELSE 'Промежуточный контроль'
END AS control_type, c.decision
FROM checkup c
LEFT JOIN process_step ps ON c.process_step_id = ps.process_step_id
ORDER BY c.checkup_date;

-- средняя длительность выполнения доработок по видам дефектов
SELECT d.name AS defect_name, COUNT(r.rework_id) AS completed_count,
ROUND(AVG(r.completed_date - r.assigned_date), 2) AS avg_days
FROM rework r
INNER JOIN defect d ON r.defect_id = d.defect_id
WHERE r.status = 'выполнена'
GROUP BY d.defect_id, d.name
ORDER BY avg_days DESC, d.name;

-- незавершённые доработки: дефект, ответственный работник и мастер
SELECT r.rework_id, d.name AS defect_name, worker.last_name || ' ' || worker.first_name AS worker_name,
master.last_name || ' ' || master.first_name AS master_name, r.assigned_date, r.status
FROM rework r
INNER JOIN defect d ON r.defect_id = d.defect_id
INNER JOIN employee worker ON r.assigned_to = worker.employee_id
INNER JOIN employee master ON r.assigned_by = master.employee_id
WHERE r.completed_date IS NULL
ORDER BY r.assigned_date, r.rework_id;

-- представление результатов итогового контроля
CREATE OR REPLACE VIEW final_quality_report AS
SELECT c.checkup_id, pb.batch_number, c.checkup_date, c.decision
FROM checkup c
INNER JOIN product_batch pb ON c.product_batch_id = pb.product_batch_id
INNER JOIN process_step ps ON c.process_step_id = ps.process_step_id
WHERE ps.is_final = TRUE;

SELECT * FROM final_quality_report;