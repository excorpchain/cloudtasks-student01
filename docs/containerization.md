# Контейнерный запуск CloudTasks

API и PostgreSQL работают в одном Compose-проекте `cloudtasks-student01`.

| Сервис | Образ | Файл |
|---|---|---|
| `db` | `postgres:16-bookworm` | `compose.lab.yml` |
| `api` | `cloudtasks:0.4.1` | `compose.app.yml`, `Dockerfile` |

## Запуск

Нужен локальный `.env`, см. [configuration.md](configuration.md). Файлы указывают всегда в одном порядке и из корня проекта, иначе Compose выберет другой том.

```bash
docker compose -f compose.lab.yml -f compose.app.yml config --quiet
docker compose -f compose.lab.yml -f compose.app.yml build api
docker compose -f compose.lab.yml -f compose.app.yml up -d db
docker compose -f compose.lab.yml -f compose.app.yml run --rm api python -m alembic upgrade head
docker compose -f compose.lab.yml -f compose.app.yml up -d api
docker compose -f compose.lab.yml -f compose.app.yml ps
```

Миграции выполняются отдельной командой, а не при каждом старте API.

## Сеть

- Внутри `api` адрес базы `db:5432`. `127.0.0.1` там означает сам контейнер API.
- API доступен на хосте по адресу `127.0.0.1:8080`. Порт публикует `ports`, `EXPOSE` его только описывает.
- `api` запускается после готовности `db` (`service_healthy`).

## Секреты

`.dockerignore` не пускает `.env` в контекст сборки. Пароль и ключ Compose передаёт контейнеру только при запуске. Полный вывод `compose config` и `docker inspect` содержит секреты, публиковать его нельзя.

## Изменение кода

`restart` запускает прежний контейнер со старым кодом. Новый код требует сборки и пересоздания:

```bash
docker compose -f compose.lab.yml -f compose.app.yml build api
docker compose -f compose.lab.yml -f compose.app.yml up -d --no-deps --force-recreate api
```

## Данные

Задачи и профили хранятся в томе `cloudtasks-student01_lab_db` и не зависят от контейнера API. Том не заменяет резервную копию, `down -v` удаляет его.
