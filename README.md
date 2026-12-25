# CloudTasks

Облачный сервис для управления задачами. Серверная часть написана на Python и FastAPI.

## Запуск

Команды выполняются из корня проекта:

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
| `app/api/tasks.py` | API задач `/tasks` и хранилище в памяти |
| `app/schemas/task.py` | Модели `TaskInput` и `TaskOut`: поля задачи и правила проверки |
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

Группа `/tasks` в файле `app/api/tasks.py` создаёт, читает, заменяет, фильтрует и удаляет задачи. Полный контракт описан в [docs/api-tasks.md](docs/api-tasks.md).

```bash
curl -i -X POST http://127.0.0.1:8000/tasks -H 'Content-Type: application/json' --data '{"title":"Study API","priority":"high"}'
curl -i 'http://127.0.0.1:8000/tasks?status=new'
```

Номер задачи назначает сервер, для чтения, замены и удаления его нужно взять из ответа POST: `/tasks/{task_id}`.

Задачи хранятся только в памяти процесса. После перезапуска сервера или сохранения Python-файла при `--reload` список пуст. Не запускайте несколько работников Uvicorn: у каждого было бы своё хранилище.

## База данных

Служба PostgreSQL описана в `compose.lab.yml`, данные хранятся в томе `lab_db`. Модель описана в [docs/data-model.md](docs/data-model.md).

Пароль в репозитории не хранится. Перед запуском его задают в терминале скрытым вводом, для существующего тома нужен прежний пароль:

```bash
read -r -s -p 'Пароль БД: ' LAB_DB_PASSWORD; echo; export LAB_DB_PASSWORD
docker compose -f compose.lab.yml up -d db
docker compose -f compose.lab.yml exec -T db pg_isready -U cloudtasks -d cloudtasks
```

Схема и данные загружаются в пустую базу один раз:

```bash
docker compose -f compose.lab.yml exec -T db psql -U cloudtasks -d cloudtasks -v ON_ERROR_STOP=1 < db/01-schema.sql
docker compose -f compose.lab.yml exec -T db psql -U cloudtasks -d cloudtasks -v ON_ERROR_STOP=1 < db/02-demo.sql
```

Проверки `db/03-checks.sql` можно запускать повторно, изменения отменяются. Команда `down -v` удаляет том вместе с данными.

## Состояние проекта

Работают группа `/lab` и API задач `/tasks`, контракт API описан в каталоге `docs`. Структура PostgreSQL создана и проверена.

API пока хранит задачи в памяти процесса. Следующий этап — подключение API к базе.
