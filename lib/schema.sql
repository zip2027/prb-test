-- =====================================================================
-- Система ТОиР АО «ПМЗ». СУБД: PostgreSQL 13+
-- Структура БД по документу «Сущности_исправлено» + начальные данные
-- из Приложения 6. Скрипт рассчитан на пустую БД.
-- =====================================================================

BEGIN;

-- ---------------------------------------------------------------------
-- 1. ТАБЛИЦЫ
-- ---------------------------------------------------------------------

-- Цех (внешние ключи на пользователей добавляются ниже: циклическая связь)
CREATE TABLE workshop (
    id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name        VARCHAR(100) NOT NULL UNIQUE,
    short_name  VARCHAR(20)  NOT NULL UNIQUE,
    purpose     TEXT,
    head_id     INT,   -- начальник цеха
    master_id   INT    -- мастер цеха
);

CREATE TABLE equipment_kind (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE equipment_model (
    id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name     VARCHAR(100) NOT NULL,
    kind_id  INT NOT NULL REFERENCES equipment_kind(id),
    UNIQUE (kind_id, name)
);

CREATE TABLE equipment_status (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE equipment (
    id                INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    inventory_number  VARCHAR(20)  NOT NULL UNIQUE,
    name              VARCHAR(150) NOT NULL,
    model_id          INT  NOT NULL REFERENCES equipment_model(id),
    commissioned_on   DATE NOT NULL,
    status_id         INT  NOT NULL REFERENCES equipment_status(id),
    workshop_id       INT  NOT NULL REFERENCES workshop(id),
    is_critical       BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE user_role (
    id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name     VARCHAR(50) NOT NULL UNIQUE,
    duties   TEXT
);

CREATE TABLE crew (
    id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name         VARCHAR(100) NOT NULL UNIQUE,
    workshop_id  INT NOT NULL REFERENCES workshop(id),
    foreman_id   INT   -- бригадир
);

CREATE TABLE app_user (
    id             INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name      VARCHAR(150) NOT NULL,
    email          VARCHAR(150) NOT NULL UNIQUE,
    password_hash  VARCHAR(255) NOT NULL,
    role_id        INT NOT NULL REFERENCES user_role(id),
    workshop_id    INT REFERENCES workshop(id),
    crew_id        INT REFERENCES crew(id),
    is_active      BOOLEAN NOT NULL DEFAULT TRUE
);

-- Закрываем циклические связи
ALTER TABLE workshop ADD CONSTRAINT fk_workshop_head   FOREIGN KEY (head_id)    REFERENCES app_user(id);
ALTER TABLE workshop ADD CONSTRAINT fk_workshop_master FOREIGN KEY (master_id)  REFERENCES app_user(id);
ALTER TABLE crew     ADD CONSTRAINT fk_crew_foreman    FOREIGN KEY (foreman_id) REFERENCES app_user(id);

CREATE TABLE refresh_token (
    id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     INT NOT NULL REFERENCES app_user(id) ON DELETE CASCADE,
    token_hash  VARCHAR(255) NOT NULL UNIQUE,
    expires_at  TIMESTAMP NOT NULL
);

CREATE TABLE audit_log (
    id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id    INT REFERENCES app_user(id),
    action     VARCHAR(50)  NOT NULL,
    entity     VARCHAR(50)  NOT NULL,
    record_id  BIGINT,
    logged_at  TIMESTAMP NOT NULL DEFAULT now()
);

-- Вид ТОиР (TO-1..TO-4, TP, KR); периодичность пуста для TP и KR
CREATE TABLE maintenance_type (
    id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code         VARCHAR(10)  NOT NULL UNIQUE,
    name         VARCHAR(100) NOT NULL,
    period_days  INT CHECK (period_days > 0),
    description  TEXT
);

CREATE TABLE maintenance_norm (
    id                INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id          INT NOT NULL REFERENCES equipment_model(id),
    maintenance_id    INT NOT NULL REFERENCES maintenance_type(id),
    hours_min         NUMERIC(6,1) NOT NULL CHECK (hours_min > 0),
    hours_max         NUMERIC(6,1) NOT NULL,
    UNIQUE (model_id, maintenance_id),
    CHECK (hours_max >= hours_min)
);

CREATE TABLE unit (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE warehouse (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE material (
    id             INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code           VARCHAR(10)  NOT NULL UNIQUE,
    name           VARCHAR(150) NOT NULL,
    unit_id        INT NOT NULL REFERENCES unit(id),
    stock          NUMERIC(12,2) NOT NULL CHECK (stock >= 0),
    min_stock      NUMERIC(12,2) NOT NULL CHECK (min_stock >= 0),
    warehouse_id   INT NOT NULL REFERENCES warehouse(id)
);

-- Справочники заявок
CREATE TABLE request_type (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);
CREATE TABLE request_priority (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);
CREATE TABLE request_status (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(50) NOT NULL UNIQUE
);
CREATE TABLE failure_cause (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(150) NOT NULL UNIQUE
);

CREATE TABLE request (
    id                INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    equipment_id      INT NOT NULL REFERENCES equipment(id),
    type_id           INT NOT NULL REFERENCES request_type(id),
    priority_id       INT NOT NULL REFERENCES request_priority(id),
    status_id         INT NOT NULL REFERENCES request_status(id),
    maintenance_id    INT REFERENCES maintenance_type(id),   -- для плановых
    failure_cause_id  INT REFERENCES failure_cause(id),      -- для аварийных
    description       TEXT NOT NULL,
    created_by        INT NOT NULL REFERENCES app_user(id),
    crew_id           INT REFERENCES crew(id),
    created_at        TIMESTAMP NOT NULL DEFAULT now(),
    due_at            TIMESTAMP,   -- срок выполнения
    started_at        TIMESTAMP,
    finished_at       TIMESTAMP,   -- фактическое завершение
    closed_at         TIMESTAMP,
    CHECK (started_at  IS NULL OR started_at  >= created_at),
    CHECK (finished_at IS NULL OR started_at IS NULL OR finished_at >= started_at),
    CHECK (closed_at   IS NULL OR finished_at IS NULL OR closed_at >= finished_at)
);

CREATE TABLE maintenance_schedule (
    id              INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    equipment_id    INT  NOT NULL REFERENCES equipment(id),
    maintenance_id  INT  NOT NULL REFERENCES maintenance_type(id),
    planned_date    DATE NOT NULL,
    crew_id         INT  NOT NULL REFERENCES crew(id),
    request_id      INT  REFERENCES request(id),   -- пусто, пока заявка не создана
    UNIQUE (equipment_id, maintenance_id, planned_date)
);

CREATE TABLE work_report (
    id          INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id  INT NOT NULL UNIQUE REFERENCES request(id),
    author_id   INT NOT NULL REFERENCES app_user(id),
    report_text TEXT NOT NULL,
    created_at  TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE material_writeoff (
    id           INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id   INT NOT NULL REFERENCES request(id),
    material_id  INT NOT NULL REFERENCES material(id),
    quantity     NUMERIC(12,2) NOT NULL CHECK (quantity > 0),
    comment      TEXT,
    written_by   INT NOT NULL REFERENCES app_user(id),
    written_at   TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE downtime_reason (
    id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name  VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE downtime (
    id            INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    equipment_id  INT NOT NULL REFERENCES equipment(id),
    request_id    INT REFERENCES request(id),
    reason_id     INT NOT NULL REFERENCES downtime_reason(id),
    started_at    TIMESTAMP NOT NULL,
    ended_at      TIMESTAMP,   -- пусто, если простой продолжается
    CHECK (ended_at IS NULL OR ended_at >= started_at)
);

-- ---------------------------------------------------------------------
-- 2. ИНДЕКСЫ (под отчёты по цеху и периоду)
-- ---------------------------------------------------------------------
CREATE INDEX ix_equipment_workshop  ON equipment (workshop_id);
CREATE INDEX ix_equipment_status    ON equipment (status_id);
CREATE INDEX ix_app_user_workshop   ON app_user (workshop_id);
CREATE INDEX ix_app_user_crew       ON app_user (crew_id);
CREATE INDEX ix_request_equipment   ON request (equipment_id);
CREATE INDEX ix_request_status      ON request (status_id);
CREATE INDEX ix_request_created     ON request (created_at);
CREATE INDEX ix_request_cause       ON request (failure_cause_id);
CREATE INDEX ix_writeoff_request    ON material_writeoff (request_id);
CREATE INDEX ix_writeoff_material   ON material_writeoff (material_id);
CREATE INDEX ix_downtime_equipment  ON downtime (equipment_id, started_at);
CREATE INDEX ix_schedule_date       ON maintenance_schedule (planned_date);

-- ---------------------------------------------------------------------
-- 3. НАЧАЛЬНЫЕ ДАННЫЕ (Приложение 6)
-- Идентификаторы выдаются по порядку с 1 (БД пустая), поэтому
-- ссылки на справочники ниже заданы по порядку вставки.
-- ---------------------------------------------------------------------

INSERT INTO unit (name) VALUES ('л'), ('кг'), ('шт'), ('м'), ('рул');
INSERT INTO warehouse (name) VALUES ('Склад №1'), ('Склад №2'), ('Склад №3'), ('Склад №4');

INSERT INTO equipment_status (name) VALUES ('Активен'), ('В ремонте'), ('В простое');
INSERT INTO request_type (name)     VALUES ('planned'), ('emergency');
INSERT INTO request_priority (name) VALUES ('low'), ('medium'), ('high');
INSERT INTO request_status (name)   VALUES ('Новая'), ('Назначена'), ('В работе'), ('Выполнена'), ('Закрыта'), ('Отменена');
INSERT INTO failure_cause (name) VALUES
    ('Износ деталей'), ('Перегрузка'), ('Перепады напряжения'),
    ('Нарушение режима эксплуатации'), ('Заводской дефект');
INSERT INTO downtime_reason (name) VALUES ('Плановое ТО'), ('Авария'), ('Отсутствие материалов');

INSERT INTO user_role (name, duties) VALUES
 ('Главный инженер',   'Стратегическое управление ТОиР, утверждение планов и бюджетов, решения о модернизации и списании оборудования'),
 ('Начальник РМС',     'Оперативное управление ТОиР, координация мастеров и инженеров, контроль исполнения'),
 ('Инженер по ТОиР',   'Нормативы ТО, планирование профилактических работ, анализ эффективности, подготовка отчётов'),
 ('Мастер цеха',       'Управление оборудованием цеха, создание и распределение заявок, контроль выполнения, списание материалов'),
 ('Бригадир',          'Руководство бригадой, распределение задач, контроль качества работ'),
 ('Член бригады',      'Выполнение ремонтных работ, ведение документации, сообщение о дефектах'),
 ('Начальник цеха',    'Руководство цехом');

INSERT INTO workshop (name, short_name, purpose) VALUES
 ('Механосборочный цех',        'МСЦ', 'Изготовление и сборка корпусных деталей, механическая обработка заготовок'),
 ('Сварочно-термический цех',   'СТЦ', 'Сварочные работы, термическая обработка деталей, нанесение защитных покрытий'),
 ('Электротехнический цех',     'ЭТЦ', 'Ремонт и обслуживание электрооборудования, наладка систем управления, КИПиА');

INSERT INTO crew (name, workshop_id) VALUES
 ('Бригада №1', 1), ('Бригада №2', 2), ('Бригада №3', 3);

-- Пользователи. password_hash — заглушка: заменить хешами, сгенерированными приложением.
INSERT INTO app_user (full_name, email, password_hash, role_id, workshop_id) VALUES
 ('Егоров А.А.',     'egorov@pmz.example',     'CHANGE_ME', 1, NULL),
 ('Громов В.В.',     'gromov@pmz.example',     'CHANGE_ME', 2, NULL),
 ('Белов И.А.',      'belov@pmz.example',      'CHANGE_ME', 3, NULL),
 ('Зайцев П.Н.',     'zaitsev@pmz.example',    'CHANGE_ME', 3, NULL),
 ('Смирнов А.В.',    'smirnov@pmz.example',    'CHANGE_ME', 7, 1),
 ('Козлов Д.П.',     'kozlov@pmz.example',     'CHANGE_ME', 7, 2),
 ('Никифоров С.В.',  'nikiforov@pmz.example',  'CHANGE_ME', 7, 3),
 ('Иванов И.И.',     'ivanov@pmz.example',     'CHANGE_ME', 4, 1),
 ('Петров П.П.',     'petrov@pmz.example',     'CHANGE_ME', 4, 2),
 ('Сидоров С.С.',    'sidorov@pmz.example',    'CHANGE_ME', 4, 3);

UPDATE workshop SET head_id = 5, master_id = 8  WHERE id = 1;
UPDATE workshop SET head_id = 6, master_id = 9  WHERE id = 2;
UPDATE workshop SET head_id = 7, master_id = 10 WHERE id = 3;

-- Виды ТОиР
INSERT INTO maintenance_type (code, name, period_days, description) VALUES
 ('TO-1', 'Ежемесячное ТО',   30,  'Визуальный осмотр, проверка креплений, смазка, контроль температуры и вибрации, замена расходных материалов'),
 ('TO-2', 'Квартальное ТО',   90,  'Углублённая диагностика, замеры зазоров, проверка электрооборудования, замена быстроизнашивающихся деталей'),
 ('TO-3', 'Полугодовое ТО',   180, 'Полное ТО с частичной разборкой, дефектовка узлов, ремонт мелких неисправностей, калибровка'),
 ('TO-4', 'Годовое ТО',       365, 'Капитальное ТО с полной разборкой, заменой изношенных деталей, обновлением ПО, испытаниями'),
 ('TP',   'Текущий ремонт',   NULL,'Устранение внезапных отказов, замена вышедших из строя узлов и деталей'),
 ('KR',   'Капитальный ремонт', NULL,'Полное восстановление ресурса оборудования, модернизация, продление срока службы');

-- Виды оборудования и модели (порядок = EQ-001..EQ-015)
INSERT INTO equipment_kind (name) VALUES
 ('Токарно-винторезный станок'), ('Вертикально-фрезерный станок'), ('Горизонтально-расточной станок'),
 ('Круглошлифовальный станок'), ('Координатно-расточной станок'), ('Сварочный автомат'),
 ('Полуавтомат сварочный'), ('Печь муфельная'), ('Установка ТВЧ-закалки'), ('Сварочный выпрямитель'),
 ('Трансформатор силовой'), ('Частотный преобразователь'), ('Электродвигатель асинхронный'),
 ('Высоковольтный вводной шкаф'), ('Система управления конвейером');

INSERT INTO equipment_model (name, kind_id) VALUES
 ('16К20', 1), ('6Р13Ф3', 2), ('2М614', 3), ('3У131М', 4), ('2Е450', 5),
 ('АДФ-1000', 6), ('ПДГ-500', 7), ('СНОЛ-1,6.2,5.2,5/9', 8), ('УЗТ-100', 9), ('ВДУ-506', 10),
 ('ТМ-400/10', 11), ('АИР-132М4', 12), ('4А250М4У3', 13), ('ЯКНО-10', 14), ('SCADA-2000', 15);

INSERT INTO equipment (inventory_number, name, model_id, commissioned_on, status_id, workshop_id, is_critical) VALUES
 ('EQ-001', 'Токарно-винторезный станок',      1,  '2018-03-15', 1, 1, TRUE),
 ('EQ-002', 'Вертикально-фрезерный станок',    2,  '2019-07-20', 1, 1, TRUE),
 ('EQ-003', 'Горизонтально-расточной станок',  3,  '2017-11-10', 1, 1, FALSE),
 ('EQ-004', 'Круглошлифовальный станок',       4,  '2020-04-05', 1, 1, FALSE),
 ('EQ-005', 'Координатно-расточной станок',    5,  '2016-09-12', 2, 1, FALSE),
 ('EQ-006', 'Сварочный автомат',               6,  '2019-02-02', 1, 2, FALSE),
 ('EQ-007', 'Полуавтомат сварочный',           7,  '2020-05-15', 1, 2, FALSE),
 ('EQ-008', 'Печь муфельная',                  8,  '2018-08-10', 1, 2, FALSE),
 ('EQ-009', 'Установка ТВЧ-закалки',           9,  '2017-11-20', 3, 2, FALSE),
 ('EQ-010', 'Сварочный выпрямитель',           10, '2021-09-05', 1, 2, FALSE),
 ('EQ-011', 'Трансформатор силовой',           11, '2016-01-15', 1, 3, FALSE),
 ('EQ-012', 'Частотный преобразователь',       12, '2019-08-20', 1, 3, FALSE),
 ('EQ-013', 'Электродвигатель асинхронный',    13, '2020-03-10', 1, 3, FALSE),
 ('EQ-014', 'Высоковольтный вводной шкаф',     14, '2018-11-05', 2, 3, FALSE),
 ('EQ-015', 'Система управления конвейером',   15, '2021-12-12', 1, 3, FALSE);

-- Нормативы времени (п. 4.2), привязка к моделям
INSERT INTO maintenance_norm (model_id, maintenance_id, hours_min, hours_max)
SELECT m.id, t.id, v.hmin, v.hmax
FROM (VALUES
 ('16К20','TO-1',4,4),('16К20','TO-2',8,8),('16К20','TO-3',16,16),('16К20','TO-4',32,32),('16К20','TP',8,24),('16К20','KR',120,120),
 ('6Р13Ф3','TO-1',4,4),('6Р13Ф3','TO-2',8,8),('6Р13Ф3','TO-3',16,16),('6Р13Ф3','TO-4',32,32),('6Р13Ф3','TP',8,24),('6Р13Ф3','KR',120,120),
 ('АДФ-1000','TO-1',3,3),('АДФ-1000','TO-2',6,6),('АДФ-1000','TO-3',12,12),('АДФ-1000','TO-4',24,24),('АДФ-1000','TP',6,16),('АДФ-1000','KR',80,80),
 ('СНОЛ-1,6.2,5.2,5/9','TO-1',2,2),('СНОЛ-1,6.2,5.2,5/9','TO-2',5,5),('СНОЛ-1,6.2,5.2,5/9','TO-3',10,10),('СНОЛ-1,6.2,5.2,5/9','TO-4',20,20),('СНОЛ-1,6.2,5.2,5/9','TP',4,12),('СНОЛ-1,6.2,5.2,5/9','KR',60,60),
 ('ТМ-400/10','TO-1',3,3),('ТМ-400/10','TO-2',6,6),('ТМ-400/10','TO-3',12,12),('ТМ-400/10','TO-4',24,24),('ТМ-400/10','TP',8,16),('ТМ-400/10','KR',72,72),
 ('4А250М4У3','TO-1',2,2),('4А250М4У3','TO-2',4,4),('4А250М4У3','TO-3',8,8),('4А250М4У3','TO-4',16,16),('4А250М4У3','TP',4,12),('4А250М4У3','KR',48,48)
) AS v(model, code, hmin, hmax)
JOIN equipment_model m ON m.name = v.model
JOIN maintenance_type t ON t.code = v.code;

-- Материалы (п. 5.1)
INSERT INTO material (code, name, unit_id, stock, min_stock, warehouse_id) VALUES
 ('М-001', 'Масло индустриальное И-20', 1, 200, 50,  3),
 ('М-002', 'Смазка Литол-24',           2, 80,  20,  3),
 ('М-003', 'Фильтр масляный (16К20)',   3, 15,  5,   1),
 ('М-004', 'Ремень приводной (6Р13Ф3)', 3, 10,  3,   1),
 ('М-005', 'Подшипник 6-205',           3, 50,  15,  2),
 ('М-006', 'Электрод сварочный МР-3',   2, 300, 100, 4),
 ('М-007', 'Провод ПВС 3х2,5',          4, 500, 100, 2),
 ('М-008', 'Термопара ТХК',             3, 20,  5,   2),
 ('М-009', 'Масло трансформаторное',    1, 150, 50,  3),
 ('М-010', 'Изолента ПВХ',              5, 30,  10,  2);

-- График плановых ТО на 2027 год (раздел 6)
INSERT INTO maintenance_schedule (equipment_id, maintenance_id, planned_date, crew_id)
SELECT e.id, t.id, v.d::date, c.id
FROM (VALUES
 ('EQ-001','TO-2','2027-01-20','Бригада №1'), ('EQ-002','TO-1','2027-01-25','Бригада №1'),
 ('EQ-006','TO-1','2027-02-05','Бригада №2'), ('EQ-008','TO-2','2027-02-15','Бригада №2'),
 ('EQ-001','TO-1','2027-03-10','Бригада №1'), ('EQ-011','TO-1','2027-03-20','Бригада №3'),
 ('EQ-013','TO-2','2027-03-25','Бригада №3'), ('EQ-003','TO-2','2027-04-05','Бригада №1'),
 ('EQ-010','TO-1','2027-04-15','Бригада №2'), ('EQ-001','TO-3','2027-05-10','Бригада №1'),
 ('EQ-008','TO-1','2027-05-20','Бригада №2'), ('EQ-011','TO-2','2027-06-05','Бригада №3'),
 ('EQ-002','TO-2','2027-07-10','Бригада №1'), ('EQ-006','TO-2','2027-08-15','Бригада №2'),
 ('EQ-001','TO-1','2027-09-10','Бригада №1'), ('EQ-008','TO-3','2027-10-05','Бригада №2'),
 ('EQ-011','TO-3','2027-11-10','Бригада №3'), ('EQ-001','TO-4','2027-12-15','Бригада №1')
) AS v(inv, code, d, crew)
JOIN equipment e ON e.inventory_number = v.inv
JOIN maintenance_type t ON t.code = v.code
JOIN crew c ON c.name = v.crew;

COMMIT;
