# Развёртывание CloudTasks

Выпуск запускается в Codespaces с профилем `APP_ENV=staging` и прежней учебной базой. Отдельной production-площадки нет.

API опубликован на порту 8080, см. [network.md](network.md). Порт 8000 из практики №24 и отчёта `report-p12.md` больше не используется.

## Версии

| Образ | Image ID | Коммит |
|---|---|---|
| `cloudtasks:0.4.1` | `sha256:3d148d2501489776af88a994ddc24a8918dfdd0dbe7d7fd2140a592e6374a42e` | `8ecda41` |
| `cloudtasks:0.4.2` | `sha256:d8791ab539497a1b5793e20b9ac809d779bd9aa7cd97a30ac0b7df1ce13a09a0` | `8ff3838` |

Схема базы у обеих версий `002_auth`, том `cloudtasks-student01_lab_db`.

## Файлы Compose

Порядок постоянный, следующий файл дополняет предыдущие:

1. `compose.lab.yml` — база и том;
2. `compose.app.yml` — API, сеть, секреты, healthcheck;
3. `compose.deploy.yml` — образ из `CLOUDTASKS_IMAGE`, `staging`, политика перезапуска.

## Выпуск

```bash
docker build -t cloudtasks:0.4.2 .
export CLOUDTASKS_IMAGE=cloudtasks:0.4.2
docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml run --rm --no-deps api python -m alembic upgrade head
docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml up -d --no-build --pull never --no-deps --force-recreate --wait --wait-timeout 60 api
python -m scripts.release_check --base-url http://127.0.0.1:8080 --expected-version 0.4.2
```

`--no-build` берёт готовый образ, `--pull never` не обращается к registry, `--no-deps` не трогает базу.

Видимость порта 8080 в панели Ports — Private. Внешний адрес работает, пока запущен Codespace, и требует входа в GitHub.

## Приёмка

`release_check` проверяет версию, `/health`, `/docs` и ответ 401 для `/tasks` без входа. Базу, схему, вход, права и контрольную задачу проверяют отдельно.

## Откат

Повторить `up` и `release_check` с `CLOUDTASKS_IMAGE=cloudtasks:0.4.1` и ожидаемой версией 0.4.1. Откат возможен, потому что схема не менялась. Данные он не восстанавливает: записи, созданные после выпуска, остаются в базе.

`restart: unless-stopped` перезапускает упавший процесс, но не включает остановленный Codespace и не создаёт резервных копий.
