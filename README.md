# CloudTasks

Облачный сервис для управления задачами. Серверная часть написана на Python и FastAPI, данные хранятся в PostgreSQL. Пользователи входят по email и паролю, доступ к задачам зависит от владельца и роли.

## Запуск

Команды выполняются из корня проекта. Приложению нужна работающая база, её подготовка описана в разделе [База данных](#база-данных), и локальный файл `.env` с настройками. Без `LAB_DB_PASSWORD` и `AUTH_SECRET` приложение не запустится.

```bash
python -m pip install -r requirements-lock.txt
python -m scripts.prepare_local_env
python -m scripts.config_check
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

`prepare_local_env` нужен один раз: он запрашивает секреты скрытым вводом и создаёт `.env`. После изменения `.env` приложение перезапускают. Источники настроек, приоритет и запуск в отдельной Python-среде описаны в [docs/configuration.md](docs/configuration.md).

Проверка в другом терминале: `curl http://127.0.0.1:8000/health`, ожидается `{"status":"ok"}`. В Codespaces порт 8000 открывается через панель Ports, документация API находится по адресу `/docs`. Адрес Codespaces временный и не заменяет постоянное развёртывание.

## Запуск в контейнерах

С тем же `.env` API и база запускаются через Docker Compose, Python на хосте не нужен:

```bash
docker compose -f compose.lab.yml -f compose.app.yml build api
docker compose -f compose.lab.yml -f compose.app.yml run --rm api python -m alembic upgrade head
docker compose -f compose.lab.yml -f compose.app.yml up -d api
```

API в контейнере доступен по адресу `http://127.0.0.1:8080`, карта адресов находится в [docs/network.md](docs/network.md). Сеть, том, секреты и обновление кода описаны в [docs/containerization.md](docs/containerization.md).

## Выпуск

Версию для запуска выбирает переменная `CLOUDTASKS_IMAGE` и третий файл `compose.deploy.yml`. Порядок выпуска, приёмки и отката описан в [docs/deployment.md](docs/deployment.md). Быстрая проверка:

```bash
python -m scripts.release_check --base-url http://127.0.0.1:8080 --expected-version 0.4.2
```

## Резервная копия

Копию базы создаёт `scripts/backup_p14.sh`, учебную базу из копии восстанавливает `scripts/restore_p14.sh`. Порядок и стратегия описаны в [docs/backup.md](docs/backup.md). Каталог `backups/` в Git не попадает.

## Журналы и мониторинг

Четвёртый файл `compose.monitor.yml` включает ротацию журналов API:

```bash
export CLOUDTASKS_IMAGE=cloudtasks:0.4.2
docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml -f compose.monitor.yml up -d --no-deps --no-build --pull never api
python -m scripts.monitor_p15 --samples 5 --interval 1 --threshold 2
```

Настройки и диагностика описаны в [docs/monitoring.md](docs/monitoring.md).

## Структура проекта

CloudTasks — одно серверное приложение, разделённое на модули.

| Файл | Назначение |
|---|---|
| `app/main.py` | Создаёт объект приложения `app` и подключает маршруты через `include_router` |
| `app/api/routes.py` | Содержит `router` и обработчики `/`, `/health`, `/about`, `/info` |
| `app/api/http_lab.py` | Группа `/lab` для изучения HTTP-запросов |
| `app/api/auth.py` | Регистрация, вход и свой профиль: `/auth/register`, `/auth/login`, `/auth/me` |
| `app/api/tasks.py` | Маршруты API задач `/tasks` |
| `app/api/admin.py` | Список профилей `/admin/users` для администратора |
| `app/api/dependencies.py` | Сессия базы, текущий пользователь по токену, проверка роли `admin` |
| `app/api/validation_errors.py` | Ошибки 422 маршрутов `/auth` без введённых значений |
| `app/core/config.py` | Единая модель настроек: чтение окружения и `.env`, проверка значений |
| `app/core/security.py` | Хеширование паролей Argon2id, создание и проверка JWT |
| `app/schemas/auth.py` | Модели регистрации, входа, профиля и токена |
| `app/schemas/task.py` | Модели `TaskInput` и `TaskOut`: поля запроса и ответа, правила проверки |
| `app/services/tasks.py` | Операции с задачами: проверка владельца и роли, запросы к базе, транзакции, ошибки 403, 404 и 409 |
| `app/db/session.py` | Подключение к PostgreSQL и сессия на каждый запрос |
| `app/models/` | ORM-модели `User` и `Task` для таблиц `users` и `tasks` |
| `migrations/`, `alembic.ini` | Миграции Alembic: `001_stage14` создаёт таблицы, `002_auth` добавляет хеш пароля |
| `scripts/` | Подготовка `.env`, проверка настроек и соединения, сверка схемы, активация демонстрационного профиля, назначение администратора, проверка выпуска и сети, копия и восстановление базы, наблюдение за API |
| `requirements-db.txt` | Пакеты для работы с базой, подключён в `requirements-lock.txt` |
| `requirements-auth.txt` | Пакеты для паролей и токенов, подключён в `requirements-lock.txt` |
| `requirements-config.txt` | Пакет для чтения `.env`, подключён в `requirements-lock.txt` |
| `.env.example` | Образец настроек без секретов |
| `compose.lab.yml` | Служба PostgreSQL 16 для разработки |
| `Dockerfile`, `.dockerignore` | Сборка образа API и файлы, исключённые из контекста |
| `compose.app.yml` | Сервис API, дополняет `compose.lab.yml` |
| `compose.deploy.yml` | Выбор образа и профиль `staging` |
| `compose.monitor.yml` | Ротация журналов API |
| `db/01-schema.sql` | Таблицы `users` и `tasks`, ключи и ограничения |
| `db/02-demo.sql` | Вымышленный пользователь и две задачи |
| `db/03-checks.sql`, `db/04-own-check.sql` | Проверки отказов при неверных данных |
| `docs/configuration.md` | Настройки: источники, приоритет, `.env`, перенос в новую среду |
| `docs/containerization.md` | Контейнерный запуск: сборка, сеть, том, обновление |
| `docs/deployment.md` | Выпуск, приёмка и откат |
| `docs/network.md` | Адреса, порты и проверка сети |
| `docs/backup.md` | Резервное копирование и восстановление |
| `docs/monitoring.md` | Журналы, пробы и диагностика |
| `docs/data-model.md` | Модель данных: поля, связь, принятые решения |
| `docs/api-tasks.md` | Контракт API: вход, права, операции с задачами, поля, коды ответов |
| `docs/api-review.md` | Разбор контракта API с примером ошибки |
| `docs/module02-plan.md` | План работ, роли и условия готовности |
| `docs/architecture.md` | Архитектурная записка: компоненты, обязанности, план развития |
| `docs/architecture.png` | Схема компонентов с отметками «реализовано» и «планируется» |

Проверка маршрутов: `curl -i http://127.0.0.1:8080/health` и страница `/docs`, где видны все подключённые маршруты.

## Маршруты HTTP-лаборатории

Файл `app/api/http_lab.py` содержит группу `/lab` для изучения HTTP-запросов. Обработчики возвращают сведения о полученном запросе, но ничего не сохраняют и не удаляют.

Группа подключена в `app/main.py` вторым вызовом `include_router`, отдельного запуска не требует.

Примеры запросов:

```bash
curl -i 'http://127.0.0.1:8080/lab/message?text=hello'
curl -i -X POST http://127.0.0.1:8080/lab/message -H 'Content-Type: application/json' --data '{"text":"hello"}'
```

## Вход и роли

Токены подписываются ключом из переменной `AUTH_SECRET` длиной не меньше 32 байт. В репозитории ключа нет, он хранится в локальном `.env`. Как его создать, описано в [docs/configuration.md](docs/configuration.md).

С новым ключом ранее выданные токены перестают действовать, поэтому при перезапуске используется прежний.

Порядок работы на странице `/docs`:

1. `POST /auth/register` создаёт профиль. Пароль содержит от 15 до 128 символов, роль всегда `user`.
2. `POST /auth/login` возвращает `access_token`, он действует 30 минут.
3. Кнопка Authorize принимает токен, после этого запросы отправляются от имени пользователя.

| Роль | Доступ |
|---|---|
| Без входа | Служебные маршруты и `/lab`, для остальных ответ 401 |
| `user` | Только свои задачи, для чужих ответ 403 |
| `admin` | Все задачи и список профилей `/admin/users` |

Роль администратора назначается только локально, для зарегистрированного пользователя с паролем:

```bash
python -m scripts.promote_admin
```

Пароли хранятся в виде хешей Argon2id. Пароли, ключ и токены не записывают в файлы, которые попадают в Git.

## API задач

Группа `/tasks` создаёт, читает, заменяет, фильтрует и удаляет задачи. Полный контракт описан в [docs/api-tasks.md](docs/api-tasks.md).

Для запросов из терминала токен вводится скрыто:

```bash
read -r -s -p 'Токен: ' TOKEN; echo
curl -i -X POST http://127.0.0.1:8080/tasks -H "Authorization: Bearer $TOKEN" -H 'Content-Type: application/json' --data '{"title":"Study API","priority":"high","due_date":"2026-12-01"}'
curl -i -H "Authorization: Bearer $TOKEN" 'http://127.0.0.1:8080/tasks?status=new'
```

Номер задачи назначает база, для чтения, замены и удаления его нужно взять из ответа POST: `/tasks/{task_id}`. Владельцем становится пользователь, который создал задачу.

Задачи хранятся в PostgreSQL и сохраняются после перезапуска приложения и службы базы.

## База данных

Служба PostgreSQL описана в `compose.lab.yml`, данные хранятся в томе `lab_db`. Модель описана в [docs/data-model.md](docs/data-model.md).

Пароль в репозитории не хранится. Docker Compose и приложение берут его из `.env`, для существующего тома нужен прежний пароль:

```bash
docker compose -f compose.lab.yml up -d db
docker compose -f compose.lab.yml exec -T db pg_isready -U cloudtasks -d cloudtasks
```

Параметры приложения:

| Переменная | Значение по умолчанию |
|---|---|
| `APP_ENV` | `development` |
| `DB_HOST` | `127.0.0.1` |
| `DB_PORT` | `5432` |
| `DB_USER` | `cloudtasks` |
| `DB_NAME` | `cloudtasks` |
| `LAB_DB_PASSWORD` | Нет, обязателен |
| `AUTH_SECRET` | Нет, обязателен |

Версией схемы управляет Alembic. В пустой базе таблицы создают миграции, профили появляются после регистрации:

```bash
python -m alembic upgrade head
```

Если таблицы уже созданы файлом `db/01-schema.sql`, начальная миграция не выполняется повторно. Сначала структура сверяется с эталоном, и только после `PASS` база отмечается начальной версией и обновляется:

```bash
python -m scripts.verify_stage14
python -m alembic stamp 001_stage14
python -m alembic upgrade head
```

У демонстрационного профиля из `db/02-demo.sql` пароля нет, войти им нельзя. Скрипт запрашивает пароль скрытым вводом и активирует профиль, его задачи сохраняются:

```bash
python -m scripts.activate_demo
```

Проверка состояния: `python -m alembic current` показывает `002_auth (head)`, `python -m alembic check` не находит расхождений моделей с базой, `python -m scripts.db_check` выводит задачи. Откат `002_auth` не предусмотрен, чтобы не удалить пароли.

Проверки `db/03-checks.sql` можно запускать повторно, изменения отменяются. Команда `down -v` удаляет том вместе с данными.

## Состояние проекта

Версия 0.4.2 развёрнута в облачной лаборатории Codespaces: API и PostgreSQL работают в контейнерах, настройки читает одна проверяемая модель. Пользователи регистрируются и входят по паролю, сервер проверяет токен, роль и владельца при каждом обращении к задачам. Данные хранятся в PostgreSQL, схема находится под управлением Alembic. Контракт API и модель данных описаны в каталоге `docs`.

Отзыва токенов, смены и восстановления пароля, ограничения числа попыток входа пока нет. Настроены сетевой доступ, копирование базы и мониторинг. Следующий этап — тестирование и диагностика.
