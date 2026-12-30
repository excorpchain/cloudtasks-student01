-- Только чтение: полный состав строк и состояние identity-последовательностей.
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY;
SET LOCAL TIME ZONE 'UTC';
SELECT 'schema', version_num FROM public.alembic_version ORDER BY version_num;
SELECT 'users', count(*), encode(sha256(convert_to(COALESCE(jsonb_agg(to_jsonb(u) ORDER BY id)::text, '[]'), 'UTF8')), 'hex') FROM public.users u;
SELECT 'tasks', count(*), encode(sha256(convert_to(COALESCE(jsonb_agg(to_jsonb(t) ORDER BY id)::text, '[]'), 'UTF8')), 'hex') FROM public.tasks t;
SELECT 'seq_users', last_value, is_called FROM public.users_id_seq;
SELECT 'seq_tasks', last_value, is_called FROM public.tasks_id_seq;
COMMIT;
