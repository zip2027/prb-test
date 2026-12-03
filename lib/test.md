```sql
-- =====================================================================
-- Проверка бизнес-логики. Выполнять после toir_schema.sql, toir_logic.sql
-- и toir_testdata.sql (новые заявки получат id 15, 16, 17...).
-- Строки «ОК» – ожидаемое поведение, «СБОЙ» – проверка не прошла.
-- Пользователи: 3 Белов (инженер), 8 Иванов (мастер цеха 1), 9 Петров (мастер цеха 2), 2 Громов (начальник РМС)
-- =====================================================================



CALL sp_create_emergency_request(4, 'high', 'Заклинило шпиндель круглошлифовального станка', 1, 8);
SELECT id, status, workshop, is_overdue, due_at IS NOT NULL AS due_set FROM v_request_details WHERE id = 15;
SELECT 'после создания: оборудование' AS check, status FROM v_equipment_overview WHERE inventory_number = 'EQ-004';
SELECT 'открытых простоев по заявке' AS check, count(*) FROM downtime WHERE request_id = 15 AND ended_at IS NULL;

CALL sp_assign_crew(15, 1, 8);
CALL sp_start_request(15, 8);
SELECT 'после старта: оборудование' AS check, status FROM v_equipment_overview WHERE inventory_number = 'EQ-004';

SELECT 'остаток М-005 до' AS check, stock FROM material WHERE code = 'М-005';
CALL sp_write_off_material(15, 5, 2, 'Замена подшипников шпинделя', 8);
SELECT 'остаток М-005 после (ожидаем -2)' AS check, stock FROM material WHERE code = 'М-005';

CALL sp_complete_request(15, 'Заменены подшипники, шпиндель отрегулирован', 8);
SELECT 'после завершения: заявка' AS check, status FROM v_request_details WHERE id = 15;
SELECT 'после завершения: оборудование' AS check, status FROM v_equipment_overview WHERE inventory_number = 'EQ-004';
SELECT 'открытых простоев по заявке' AS check, count(*) FROM downtime WHERE request_id = 15 AND ended_at IS NULL;
CALL sp_close_request(15, 8);
SELECT 'после закрытия: заявка' AS check, status, closed_at IS NOT NULL AS closed_set FROM v_request_details WHERE id = 15;


DO $$ BEGIN CALL sp_write_off_material(15, 5, 1, 'x', 8);
  RAISE NOTICE 'СБОЙ: списание по закрытой заявке прошло'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (закрытая заявка): %', SQLERRM; END $$;
DO $$ BEGIN UPDATE request SET description = 'правка' WHERE id = 15;
  RAISE NOTICE 'СБОЙ: изменили закрытую заявку'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (изменение закрытой): %', SQLERRM; END $$;
DO $$ DECLARE v int; BEGIN CALL sp_create_emergency_request(1, 'high', 'Чужой цех', 1, 9, NULL, v);
  RAISE NOTICE 'СБОЙ: мастер цеха 2 создал заявку для цеха 1'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (чужой цех): %', SQLERRM; END $$;
DO $$ DECLARE v int; BEGIN CALL sp_create_emergency_request(1, 'high', 'Отказ токарного станка (создана инженером)', NULL, 3, NULL, v);
  RAISE NOTICE 'ОК: инженер может создавать заявки'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'СБОЙ: %', SQLERRM; END $$;
DO $$ BEGIN CALL sp_close_request(16, 8);
  RAISE NOTICE 'СБОЙ: закрыта заявка в статусе «Новая»'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (переход статуса): %', SQLERRM; END $$;
DO $$ BEGIN CALL sp_assign_crew(16, 2, 8);
  RAISE NOTICE 'СБОЙ: назначена бригада чужого цеха'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (бригада чужого цеха): %', SQLERRM; END $$;
DO $$ BEGIN INSERT INTO app_user (full_name, email, password_hash, role_id) VALUES ('Тест', 'плохой-email', 'x', 4);
  RAISE NOTICE 'СБОЙ: добавлен пользователь с плохим email'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (email): %', SQLERRM; END $$;
DO $$ BEGIN INSERT INTO app_user (full_name, email, password_hash, role_id) VALUES ('Тест', 'test@pmz.example', 'x', 4);
  RAISE NOTICE 'СБОЙ: мастер без цеха'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (мастер без цеха): %', SQLERRM; END $$;


CALL sp_assign_crew(16, 1, 2);
CALL sp_start_request(16, 8);
DO $$ BEGIN CALL sp_write_off_material(16, 5, 1, 'инженер', 3);
  RAISE NOTICE 'СБОЙ: инженер списал материал'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (инженер не списывает): %', SQLERRM; END $$;
DO $$ BEGIN CALL sp_write_off_material(16, 4, 999, 'слишком много', 8);
  RAISE NOTICE 'СБОЙ: списано больше остатка'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (недостаток): %', SQLERRM; END $$;
CALL sp_write_off_material(16, 4, 8, 'остаток упадёт ниже минимума (ожидаем WARNING)', 8);
SELECT code, stock, min_stock, shortage FROM v_low_stock_materials;
DO $$ BEGIN CALL sp_complete_request(16, 'Работы выполнены', 8);
  RAISE NOTICE 'СБОЙ: завершена аварийная заявка без причины отказа'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (нет причины отказа): %', SQLERRM; END $$;
CALL sp_complete_request(16, 'Заменён ремень', 8, 1);
CALL sp_close_request(16, 8);


INSERT INTO maintenance_schedule (equipment_id, maintenance_id, planned_date, crew_id)
VALUES (3, 1, current_date + 1, 1);                       -- EQ-003, ТО-1, завтра
SELECT schedule_id, inventory_number, maintenance_code, planned_date, days_left, request_created FROM fn_upcoming_maintenance(3);
DO $$ DECLARE v int; BEGIN CALL sp_create_planned_requests(3, 8, v); RAISE NOTICE 'СБОЙ: мастер создал плановые заявки'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (только инженер): %', SQLERRM; END $$;
CALL sp_create_planned_requests(3, 3);
SELECT id, status, maintenance_code, crew, due_at IS NOT NULL AS due_set FROM v_request_details WHERE id = 17;
SELECT 'запланированная заявка привязана к графику' AS check, count(*) FROM maintenance_schedule WHERE request_id = 17;
CALL sp_assign_crew(17, 1, 8);
CALL sp_start_request(17, 8);
CALL sp_complete_request(17, 'ТО-1 выполнено', 8);
CALL sp_close_request(17, 8);
SELECT 'следующее ТО-1 для EQ-003 запланировано' AS check, planned_date
FROM maintenance_schedule WHERE equipment_id = 3 AND maintenance_id = 1 AND request_id IS NULL;

SELECT 'мастер 1 видит заявку цеха 1' AS check, fn_can_view_request(8, 15);
SELECT 'мастер 2 не видит заявку цеха 1' AS check, fn_can_view_request(9, 15);
SELECT 'инженер видит всё' AS check, fn_can_view_request(3, 15);
SELECT 'мастер 1 не видит оборудование цеха 2' AS check, fn_can_view_equipment(8, 6);


SELECT * FROM fn_workshop_summary_report(3, (date_trunc('month', localtimestamp) - interval '2 months')::date,
                                            (date_trunc('month', localtimestamp) - interval '1 day')::date);
SELECT * FROM fn_downtime_report((date_trunc('month', localtimestamp) - interval '2 months')::date,
                                 (date_trunc('month', localtimestamp) - interval '1 day')::date);
DO $$ BEGIN PERFORM * FROM fn_workshop_summary_report(99, current_date, current_date);
  RAISE NOTICE 'СБОЙ'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (нет цеха): %', SQLERRM; END $$;
DO $$ BEGIN PERFORM * FROM fn_workshop_summary_report(1, current_date, current_date - 1);
  RAISE NOTICE 'СБОЙ'; EXCEPTION WHEN OTHERS THEN RAISE NOTICE 'ОК (период): %', SQLERRM; END $$;

SELECT entity, action, count(*) FROM audit_log GROUP BY entity, action ORDER BY entity, action;

```