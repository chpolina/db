CREATE TABLE workshop (
    workshop_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE product (
    product_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    article VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    category VARCHAR(100) NOT NULL
);

CREATE TABLE material (
    material_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    material_type VARCHAR(100) NOT NULL,
    unit VARCHAR(20) NOT NULL
);

CREATE TABLE supplier (
    supplier_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    inn VARCHAR(12) NOT NULL UNIQUE,
    phone VARCHAR(12) NOT NULL,
    email VARCHAR(255) NOT NULL,

    CHECK (inn ~ '^([0-9]{10}|[0-9]{12})$'),
    CHECK (phone ~ '^\+7[0-9]{10}$'),
    CHECK (email ~ '^[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
);

CREATE TABLE defect (
    defect_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    severity VARCHAR(30) NOT NULL,

    CHECK (severity IN ('незначительная', 'значительная', 'критическая'))
);

CREATE TABLE employee (
    employee_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name VARCHAR(50) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    middle_name VARCHAR(50),
    position VARCHAR(100) NOT NULL,
    workshop_id INTEGER,
    phone VARCHAR(12) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    role VARCHAR(50) NOT NULL,

    CONSTRAINT fk_employee_workshop FOREIGN KEY (workshop_id) 
    REFERENCES workshop(workshop_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (phone ~ '^\+7[0-9]{10}$'),
    CHECK (email ~ '^[a-zA-Z0-9._-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'),

    CHECK (role IN ('Администратор', 'Контролёр ОТК', 'Мастер цеха', 'Производственный работник'))
);

CREATE TABLE process_step (
    process_step_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    workshop_id INTEGER NOT NULL,
    is_final BOOLEAN NOT NULL DEFAULT FALSE,

    CONSTRAINT fk_process_step_workshop FOREIGN KEY (workshop_id)
    REFERENCES workshop(workshop_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE product_batch (
    product_batch_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_id INTEGER NOT NULL,
    batch_number VARCHAR(50) NOT NULL UNIQUE,
    quantity INTEGER NOT NULL CHECK (quantity > 0),

    CONSTRAINT fk_product_batch_product FOREIGN KEY (product_id)
    REFERENCES product(product_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE material_batch (
    material_batch_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    material_id INTEGER NOT NULL,
    supplier_id INTEGER NOT NULL,
    received_date DATE NOT NULL,
    quantity NUMERIC(12,3) NOT NULL CHECK (quantity > 0),

    CONSTRAINT fk_material_batch_material FOREIGN KEY (material_id)
    REFERENCES material(material_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_material_batch_supplier FOREIGN KEY (supplier_id)
    REFERENCES supplier(supplier_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE checkup (
    checkup_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    product_batch_id INTEGER,
    material_batch_id INTEGER,
    process_step_id INTEGER,
    employee_id INTEGER NOT NULL,
    decision VARCHAR(30) NOT NULL,
    checkup_date DATE NOT NULL DEFAULT CURRENT_DATE,

    CONSTRAINT fk_checkup_product_batch FOREIGN KEY (product_batch_id)
    REFERENCES product_batch(product_batch_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_checkup_material_batch FOREIGN KEY (material_batch_id)
    REFERENCES material_batch(material_batch_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_checkup_process_step FOREIGN KEY (process_step_id)
    REFERENCES process_step(process_step_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_checkup_employee FOREIGN KEY (employee_id)
    REFERENCES employee(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (decision IN ('соответствует', 'не соответствует')),

    CONSTRAINT chk_checkup_object
    CHECK ((product_batch_id IS NOT NULL AND material_batch_id IS NULL AND process_step_id IS NOT NULL)
    OR (product_batch_id IS NULL AND material_batch_id IS NOT NULL AND process_step_id IS NULL))
);

CREATE TABLE checkup_defect (
    checkup_id INTEGER NOT NULL,
    defect_id INTEGER NOT NULL,
    defect_quantity INTEGER NOT NULL CHECK (defect_quantity > 0),

    PRIMARY KEY (checkup_id, defect_id),

    CONSTRAINT fk_checkup_defect_checkup FOREIGN KEY (checkup_id)
    REFERENCES checkup(checkup_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_checkup_defect_defect FOREIGN KEY (defect_id)
    REFERENCES defect(defect_id)
    ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE rework (
    rework_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    checkup_id INTEGER NOT NULL,
    defect_id INTEGER NOT NULL,
    assigned_to INTEGER NOT NULL,
    assigned_by INTEGER NOT NULL,
    assigned_date DATE NOT NULL DEFAULT CURRENT_DATE,
    completed_date DATE,
    status VARCHAR(30) NOT NULL DEFAULT 'назначена',

    CONSTRAINT fk_rework_checkup_defect FOREIGN KEY (checkup_id, defect_id)
    REFERENCES checkup_defect(checkup_id, defect_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_rework_assigned_to FOREIGN KEY (assigned_to)
    REFERENCES employee(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CONSTRAINT fk_rework_assigned_by FOREIGN KEY (assigned_by)
    REFERENCES employee(employee_id)
    ON DELETE RESTRICT ON UPDATE CASCADE,

    CHECK (status IN ('назначена', 'в процессе', 'выполнена')),

    CONSTRAINT chk_rework_dates CHECK (completed_date IS NULL OR completed_date >= assigned_date),

    CONSTRAINT chk_rework_status_date CHECK ((status = 'выполнена' AND completed_date IS NOT NULL)
    OR (status IN ('назначена', 'в процессе') AND completed_date IS NULL))
);