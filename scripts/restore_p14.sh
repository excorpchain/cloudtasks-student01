#!/usr/bin/env bash
# Восстанавливается только cloudtasks_restore_p14; имя цели не принимается из ввода.
set -euo pipefail
umask 077
cd "$(dirname "${BASH_SOURCE[0]}")/.."
[[ $# -ge 1 && $# -le 2 ]] || { echo "Нужен путь backups/p14-*.dump и необязательный --replace-lab-copy" >&2; exit 2; }
dump=$1
mode=${2:-}
[[ "$dump" == backups/p14-*.dump && "$dump" != *..* && -s "$dump" && -f "$dump" && ! -L "$dump" ]] || { echo "Нужен собственный непустой архив в backups" >&2; exit 2; }
[[ -z "$mode" || "$mode" == --replace-lab-copy ]] || { echo "Неизвестный режим" >&2; exit 2; }
[[ "${CLOUDTASKS_IMAGE:-}" == "cloudtasks:0.4.2" ]] || { echo "Выберите CLOUDTASKS_IMAGE=cloudtasks:0.4.2" >&2; exit 2; }
compose=(docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml)
target=cloudtasks_restore_p14
[[ "$target" != cloudtasks ]] || exit 2
[[ -z "$(docker ps -q --filter 'name=^/cloudtasks-restore-p14$')" ]] || { echo "Сначала завершите отдельный API cloudtasks-restore-p14" >&2; exit 1; }
[[ -s "$dump.sha256" && -s "$dump.inventory.txt" && -s "$dump.meta.txt" ]] || { echo "Нет полного комплекта файлов копии" >&2; exit 1; }
sha256sum -- "$dump" "$dump.inventory.txt" "$dump.meta.txt" | cmp -s - "$dump.sha256" || { echo "Контрольные суммы комплекта не совпали" >&2; exit 1; }
"${compose[@]}" exec -T db pg_restore --list < "$dump" > /dev/null
options=(--exit-on-error --single-transaction --no-owner --no-acl)
if [[ -z "$mode" ]]; then
  # Если цель уже существует, createdb завершится ошибкой до pg_restore.
  "${compose[@]}" exec -T db createdb -U cloudtasks --template=template0 --owner=cloudtasks -- "$target"
else
  # Очищаются объекты только в явной учебной цели. --create никогда не используется.
  options+=(--clean --if-exists)
fi
"${compose[@]}" exec -T db pg_restore -U cloudtasks -d "$target" "${options[@]}" < "$dump"
check=$(mktemp backups/.p14-check.XXXXXX)
trap 'rm -f -- "$check"' EXIT
"${compose[@]}" exec -T db psql -X -q -A -t -F '|' -v ON_ERROR_STOP=1 -U cloudtasks -d "$target" < scripts/p14-inventory.sql > "$check"
cmp -s "$dump.inventory.txt" "$check" || { echo "Восстановление не прошло сравнение полного состава строк и последовательностей" >&2; exit 1; }
printf 'Проверено восстановление: %s
' "$target"
