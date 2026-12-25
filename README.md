# CloudTasks начальный проект

Это готовый проверочный сервер занятия №2. Создание собственного сервера предусмотрено занятием №4. Запускать команды из корня проекта.

```bash
python -m pip install -r requirements-lock.txt
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

В другом терминале: `curl http://127.0.0.1:8000/health`. Ожидается `{"status":"ok"}`. В Codespaces открыть порт 8000 через панель Ports; проверить `/`, `/health`, `/docs`. URL Codespaces не является постоянным production-развёртыванием.

Преподаватель: опубликовать этот каталог как шаблонный репозиторий, выполнить облачную приёмку из спецификации. Файл compose.lab.yml предназначен только для пробы PostgreSQL; переменная LAB_DB_PASSWORD должна быть задана до запуска. Не хранить пароль в репозитории.

## Структура проекта

CloudTasks — одно серверное приложение, разделённое на модули.

| Файл | Назначение |
|---|---|
| `app/main.py` | Создаёт объект приложения `app` и подключает маршруты через `include_router` |
| `app/api/routes.py` | Содержит `router` и обработчики `/`, `/health`, `/about`, `/info` |
| `app/api/http_lab.py` | Учебная группа `/lab` для изучения HTTP-запросов |
| `app/api/tasks.py` | API задач `/tasks` и хранилище в памяти |
| `app/schemas/task.py` | Модели `TaskInput` и `TaskOut`: поля задачи и правила проверки |
| `docs/api-tasks.md` | Контракт API задач: операции, поля, коды ответов |
| `docs/architecture.md` | Архитектурная записка: компоненты, обязанности, план развития |
| `docs/architecture.png` | Схема компонентов с отметками «реализовано» и «планируется» |

Запуск из корня проекта:

```bash
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Проверка маршрутов: `curl -i http://127.0.0.1:8000/health` и страница `/docs`, где видны все подключённые маршруты.

## Учебные маршруты HTTP

Файл `app/api/http_lab.py` содержит группу `/lab` для изучения HTTP-запросов. Обработчики возвращают сведения о полученном запросе, но ничего не сохраняют и не удаляют.

Группа подключена в `app/main.py` вторым вызовом `include_router`, отдельного запуска не требует. Сервер запускается прежней командой:

```bash
python -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Примеры запросов:

```bash
curl -i 'http://127.0.0.1:8000/lab/message?text=student01'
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
