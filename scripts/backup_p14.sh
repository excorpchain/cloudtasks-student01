#!/usr/bin/env bash
# Запуск: bash scripts/backup_p14.sh. API должен быть остановлен на время снимка.
set -euo pipefail
umask 077
cd "$(dirname "${BASH_SOURCE[0]}")/.."
[[ $# -eq 0 ]] || { echo "Аргументы не требуются" >&2; exit 2; }
[[ "${CLOUDTASKS_IMAGE:-}" == "cloudtasks:0.4.2" ]] || { echo "Выберите CLOUDTASKS_IMAGE=cloudtasks:0.4.2" >&2; exit 2; }
compose=(docker compose -f compose.lab.yml -f compose.app.yml -f compose.deploy.yml)
[[ -z "$("${compose[@]}" ps --status running -q api)" ]] || { echo "Сначала остановите api; db оставьте запущенной" >&2; exit 1; }
mkdir -p backups
work=$(mktemp -d backups/.p14-work.XXXXXX)
cleanup() {
  rm -f -- "$work/archive.dump" "$work/before.txt" "$work/after.txt"
  rmdir -- "$work" 2>/dev/null || true
}
trap cleanup EXIT
inventory() {
  "${compose[@]}" exec -T db psql -X -q -A -t -F '|' -v ON_ERROR_STOP=1 -U cloudtasks -d cloudtasks < scripts/p14-inventory.sql
}
inventory > "$work/before.txt"
[[ "$(head -n 1 "$work/before.txt")" == 'schema|002_auth' ]] || { echo "Ожидалась схема 002_auth" >&2; exit 1; }
"${compose[@]}" exec -T db pg_dump -U cloudtasks -d cloudtasks --format=custom --no-owner --no-acl > "$work/archive.dump"
[[ -s "$work/archive.dump" ]] || { echo "Архив пуст" >&2; exit 1; }
"${compose[@]}" exec -T db pg_restore --list < "$work/archive.dump" > /dev/null
inventory > "$work/after.txt"
cmp -s "$work/before.txt" "$work/after.txt" || { echo "Во время копирования данные или последовательности изменились; повторите после прекращения записей" >&2; exit 1; }
dump="backups/p14-$(date -u +%Y%m%dT%H%M%SZ)-$$.dump"
[[ ! -e "$dump" ]] || { echo "Имя архива уже занято" >&2; exit 1; }
mv -- "$work/archive.dump" "$dump"
mv -- "$work/before.txt" "$dump.inventory.txt"
{
  printf 'source_database=cloudtasks
format=custom
app_version=0.4.2
schema=002_auth
'
  printf 'created_utc=%s
' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  "${compose[@]}" exec -T db pg_dump --version
} > "$dump.meta.txt"
sha256sum -- "$dump" "$dump.inventory.txt" "$dump.meta.txt" > "$dump.sha256"
printf '%s
' "$dump"
