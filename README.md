# CloudTasks

Облачный сервис для управления задачами. Серверная часть написана на Python и FastAPI, задачи хранятся в PostgreSQL.

## Запуск

Команды выполняются из корня проекта. Приложению нужна работающая база, её подготовка описана в разделе [База данных](#база-данных). Без переменной `LAB_DB_PASSWORD` приложение не запустится.

```bash
python -m pip install -r requirements-lock.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Проверка в другом терминале: `curl http://127.0.0.1:8000/health`, ожидается `{"status":"ok"}`. В Codespaces порт 8000 открывается через панель Ports, документация API находится по адресу `/docs`. Адрес Codespaces временный и не заменяет постоянное развёртывание.

## Структура проекта

CloudTasks — одно серверное приложение, разделённое на модули.

| Файл | Назначение |
|---|---|
| `app/main.py` | Создаёт объект приложения `app` и подключает маршруты через `include_router` |
| `app/api/routes.py` | Содержит `router` и обработчики `/`, `/health`, `/about`, `/info` |
| `app/api/http_lab.py` | Группа `/lab` для изучения HTTP-запросов |
| `app/api/tasks.py` | Маршруты API задач `/tasks` |
| `app/schemas/task.py` | Модели `TaskInput` и `TaskOut`: поля запроса и ответа, правила проверки |
| `app/services/tasks.py` | Операции с задачами: запросы к базе, транзакции, ошибки 404, 409 и 503 |
| `app/db/session.py` | Подключение к PostgreSQL и сессия на каждый запрос |
| `app/models/` | ORM-модели `User` и `Task` для таблиц `users` и `tasks` |
| `migrations/`, `alembic.ini` | Миграции Alembic, начальная версия `001_stage14` |
| `scripts/` | Проверка соединения, сверка схемы, подготовка демонстрационного профиля |
| `requirements-db.txt` | Пакеты для работы с базой, подключён в `requirements-lock.txt` |
| `compose.lab.yml` | Служба PostgreSQL 16 для разработки |
| `db/01-schema.sql` | Таблицы `users` и `tasks`, ключи и ограничения |
| `db/02-demo.sql` | Вымышленный пользователь и две задачи |
| `db/03-checks.sql`, `db/04-own-check.sql` | Проверки отказов при неверных данных |
| `docs/data-model.md` | Модель данных: поля, связь, принятые решения |
| `docs/api-tasks.md` | Контракт API задач: операции, поля, коды ответов |
| `docs/api-review.md` | Разбор контракта API с примером ошибки |
| `docs/module02-plan.md` | План работ, роли и условия готовности |
| `docs/architecture.md` | Архитектурная записка: компоненты, обязанности, план развития |
| `docs/architecture.png` | Схема компонентов с отметками «реализовано» и «планируется» |

Проверка маршрутов: `curl -i http://127.0.0.1:8000/health` и страница `/docs`, где видны все подключённые маршруты.

## Маршруты HTTP-лаборатории

Файл `app/api/http_lab.py` содержит группу `/lab` для изучения HTTP-запросов. Обработчики возвращают сведения о полученном запросе, но ничего не сохраняют и не удаляют.

Группа подключена в `app/main.py` вторым вызовом `include_router`, отдельного запуска не требует.

Примеры запросов:

```bash
curl -i 'http://127.0.0.1:8000/lab/message?text=hello'
curl -i -X POST http://127.0.0.1:8000/lab/message -H 'Content-Type: application/json' --data '{"text":"hello"}'
```

## API задач

Группа `/tasks` создаёт, читает, заменяет, фильтрует и удаляет задачи. Полный контракт описан в [docs/api-tasks.md](docs/api-tasks.md).

```bash
curl -i -X POST http://127.0.0.1:8000/tasks -H 'Content-Type: application/json' --data '{"title":"Study API","priority":"high","due_date":"2026-12-01"}'
curl -i 'http://127.0.0.1:8000/tasks?status=new'
```

Номер задачи назначает база, для чтения, замены и удаления его нужно взять из ответа POST: `/tasks/{task_id}`.

Задачи хранятся в PostgreSQL и сохраняются после перезапуска приложения и службы базы. Пути, коды успешных ответов и правила проверки прежних полей не изменились, в ответ добавлены `due_date`, `owner_id`, `created_at` и `updated_at`.

## База данных

Служба PostgreSQL описана в `compose.lab.yml`, данные хранятся в томе `lab_db`. Модель описана в [docs/data-model.md](docs/data-model.md).

Пароль в репозитории не хранится. Перед запуском его задают в терминале скрытым вводом, для существующего тома нужен прежний пароль:

```bash
read -r -s -p 'Пароль БД: ' LAB_DB_PASSWORD; echo; export LAB_DB_PASSWORD
docker compose -f compose.lab.yml up -d db
docker compose -f compose.lab.yml exec -T db pg_isready -U cloudtasks -d cloudtasks
```

Параметры подключения приложения:

| Переменная | Значение по умолчанию |
|---|---|
| `DB_HOST` | `127.0.0.1` |
| `DB_PORT` | `5432` |
| `DB_USER` | `cloudtasks` |
| `DB_NAME` | `cloudtasks` |
| `LAB_DB_PASSWORD` | Нет, задаётся в терминале |

Версией схемы управляет Alembic. В пустой базе таблицы создаёт миграция, затем добавляется демонстрационный профиль владельца:

```bash
python -m alembic upgrade head
python -m scripts.prepare_demo
```

Если таблицы уже созданы файлом `db/01-schema.sql`, миграция не выполняется повторно. Сначала структура сверяется с эталоном, и только после `PASS` база отмечается начальной версией:

```bash
python -m scripts.verify_stage14
python -m alembic stamp 001_stage14
python -m scripts.prepare_demo
```

Проверка состояния: `python -m alembic current` показывает `001_stage14 (head)`, `python -m alembic check` не находит расхождений моделей с базой, `python -m scripts.db_check` выводит задачи.

Проверки `db/03-checks.sql` можно запускать повторно, изменения отменяются. Команда `down -v` удаляет том вместе с данными.

## Состояние проекта

Версия 0.3.0: API задач `/tasks` работает с PostgreSQL через SQLAlchemy, схема находится под управлением Alembic. Контракт API и модель данных описаны в каталоге `docs`.

Аутентификации пока нет: все новые задачи получают одного демонстрационного владельца. Следующий этап — вход пользователей и проверка прав доступа.
