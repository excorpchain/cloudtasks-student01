# Сетевой доступ CloudTasks

| Откуда | Куда | Адрес |
|---|---|---|
| Браузер | API через проброс Codespaces | HTTPS-адрес порта 8080 из панели Ports |
| Терминал Codespace | Опубликованный API | `http://127.0.0.1:8080` |
| Контейнер `api` | Сам API | `http://127.0.0.1:8000` |
| Контейнер `api` | PostgreSQL | `db:5432` |

## Публикация API

В `compose.app.yml` задана одна публикация `127.0.0.1:8080:8000`: порт 8080 хоста ведёт на порт 8000 контейнера. Uvicorn и healthcheck работают внутри контейнера и используют 8000. Имя `db` действует только в сети Compose.

## Проброс Codespaces

В панели Ports нужен только порт 8080: видимость Private, протокол HTTP. Порт базы 5432 наружу не пробрасывается. GitHub проверяет доступ к адресу, CloudTasks отдельно проверяет токен и роль.

Адрес работает, пока запущен Codespace. После остановки запускают Codespace и сервисы и заново проверяют панель Ports.

## Проверка

```bash
docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml port api 8000
python -m scripts.release_check --base-url http://127.0.0.1:8080 --expected-version 0.4.2
docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml exec -T api python - --host db --port 5432 < scripts/network_probe.py
```

`network_probe` проверяет имя и TCP-соединение, причину ошибки показывают поля `dns` и `tcp`. Пароль, схему и данные проверяют `scripts.db_check` и чтение задачи через API.
