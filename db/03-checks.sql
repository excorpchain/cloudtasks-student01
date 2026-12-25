-- Проверки ожидаемых отказов: все пробные изменения откатываются.
BEGIN;
DO $$
DECLARE uid INTEGER; absent_id INTEGER;
BEGIN
    SELECT id INTO STRICT uid FROM users WHERE email = 'student01@example.invalid';
    SELECT coalesce(max(id), 0) + 1000 INTO absent_id FROM users;
    BEGIN
        INSERT INTO users (name, email) VALUES ('Дубликат', 'student01@example.invalid');
        RAISE EXCEPTION 'ОШИБКА: UNIQUE не сработал';
    EXCEPTION WHEN unique_violation THEN RAISE NOTICE 'PASS: повтор email запрещён'; END;
    BEGIN
        INSERT INTO tasks (title, owner_id) VALUES ('Нет владельца', absent_id);
        RAISE EXCEPTION 'ОШИБКА: FK не сработал';
    EXCEPTION WHEN foreign_key_violation THEN RAISE NOTICE 'PASS: неизвестный владелец запрещён'; END;
    BEGIN
        INSERT INTO tasks (title, status, owner_id) VALUES ('Неверный статус', 'closed', uid);
        RAISE EXCEPTION 'ОШИБКА: CHECK status не сработал';
    EXCEPTION WHEN check_violation THEN RAISE NOTICE 'PASS: неверный статус запрещён'; END;
    BEGIN
        INSERT INTO tasks (title, owner_id) VALUES (E' \t\n', uid);
        RAISE EXCEPTION 'ОШИБКА: CHECK title не сработал';
    EXCEPTION WHEN check_violation THEN RAISE NOTICE 'PASS: пустое название запрещено'; END;
    BEGIN
        DELETE FROM users WHERE id = uid;
        RAISE EXCEPTION 'ОШИБКА: RESTRICT не сработал';
    EXCEPTION WHEN foreign_key_violation THEN RAISE NOTICE 'PASS: владелец с задачами сохранён'; END;
END $$;
ROLLBACK;
SELECT t.id, t.title, t.status, t.priority, u.email AS owner
FROM tasks AS t JOIN users AS u ON u.id = t.owner_id ORDER BY t.id;
