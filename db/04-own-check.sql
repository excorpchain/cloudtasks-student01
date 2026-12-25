-- Самостоятельная проверка: приоритет urgent не входит в допустимый список.
-- Ожидается отказ CHECK с именем tasks_priority_check.
-- Запускать без ON_ERROR_STOP: после ошибки psql должен дойти до ROLLBACK.
BEGIN;
INSERT INTO tasks (title, priority, owner_id)
SELECT 'Проверка неверного приоритета', 'urgent', id FROM users
WHERE email = 'student01@example.invalid';
ROLLBACK;

-- Задачи в работе вместе с адресом владельца.
SELECT t.id, t.title, t.status, u.email AS owner
FROM tasks AS t JOIN users AS u ON u.id = t.owner_id
WHERE t.status = 'in_progress' ORDER BY t.id;
