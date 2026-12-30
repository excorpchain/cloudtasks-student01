# Журналы и мониторинг CloudTasks

## Журналы

`compose.monitor.yml` включает для API драйвер `local` с ротацией: до 3 файлов по 10 МБ. Файл указывают четвёртым, иначе при следующем `up` настройка пропадёт.

```bash
export CLOUDTASKS_IMAGE=cloudtasks:0.4.2
CT=(docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml -f compose.monitor.yml)
"${CT[@]}" up -d --no-deps --no-build --pull never api
docker inspect --format "{{json .HostConfig.LogConfig}}" "$("${CT[@]}" ps -q api)"
"${CT[@]}" logs --timestamps --since 10m --tail 80 api
```

Ротация ограничивает размер, а не срок хранения. При пересоздании контейнера его журнал теряется. Полный вывод `inspect` и `compose config` содержит секреты, публиковать его нельзя.

## Наблюдение

```bash
python -m scripts.monitor_p15 --samples 5 --interval 1 --threshold 2
docker stats --no-stream
```

Проба запрашивает `/health` на `127.0.0.1:8080`, успех — код 200 и `status=ok`. Тайм-аут 2 секунды. Два отказа подряд дают `ALERT`, первый успех после него — `RECOVERY`. Код завершения 1 означает, что в окне был отказ. Вывод сохраняют в `observations/`, в Git каталог не попадает.

## Диагностика

- Уточнить время, порт и маршрут пробы.
- `status=null`: ответа от API нет, проверить `ps` и журнал контейнера.
- 401 или 403: API работает, проверить вход и роль.
- `/health` успешен, а задачи не открываются: проверить базу через `scripts.db_check`.
- Если API остановлен: `"${CT[@]}" start api`.
- После восстановления проверить `release_check` и прочитать контрольную задачу.
