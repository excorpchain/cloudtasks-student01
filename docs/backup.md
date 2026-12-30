# Резервное копирование CloudTasks

Копируется база `cloudtasks`: профили, задачи и схема `002_auth`. Код хранится в Git, `.env` — отдельно в защищённом месте.

## Создание копии

На время копирования останавливается только API, база работает.

```bash
export CLOUDTASKS_IMAGE=cloudtasks:0.4.2
docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml stop api
P14_DUMP=$(bash scripts/backup_p14.sh)
docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml start api
sha256sum --check "$P14_DUMP.sha256"
```

В `backups/` появляются архив `pg_dump` в формате custom, инвентаризация, метаданные и SHA-256. В архиве есть хеши паролей, поэтому каталог исключён из Git.

## Восстановление

```bash
bash scripts/restore_p14.sh "$P14_DUMP"
bash scripts/restore_p14.sh "$P14_DUMP" --replace-lab-copy
```

Первая команда создаёт учебную базу `cloudtasks_restore_p14`, вторая восстанавливает её повторно. Рабочую базу скрипт не меняет. Скрипт сверяет схему, строки и последовательности с инвентаризацией.

Затем копию проверяют через отдельный API на порту 8081: имя базы, вход, роль, своя задача и 403 на чужую.

```bash
docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml run --rm --no-deps --pull never --name cloudtasks-restore-p14 -p 127.0.0.1:8081:8000 -e DB_NAME=cloudtasks_restore_p14 api
```

## Стратегия

| Параметр | Предложение |
|---|---|
| RPO | 24 часа |
| RTO | 30 минут |
| Частота | Раз в сутки и перед каждой миграцией |
| Поколения | 7 ежедневных и 4 еженедельных |
| Хранение | Защищённое хранилище вне Codespace |
| Пробное восстановление | Раз в месяц, отвечает владелец проекта |

Для RPO копии должны создаваться по расписанию, для RTO нужны доступная копия, образ и `.env`. Старую копию удаляют после проверки новой.

Сейчас реализованы ручная логическая копия, отдельная база в том же кластере и проверка через отдельный API. Расписания и внешнего хранилища пока нет, потеря Codespace уничтожит и базу, и копию.
