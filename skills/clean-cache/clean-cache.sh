#!/usr/bin/env bash
# Кэш сборок Rust: чистит его, когда на диске мало места.
#   clean-cache.sh [--dry-run | --all] <папка>...
# Без ключей — только если на диске папки меньше MIN_FREE_GB (20), и пока не станет GOAL_FREE_GB (40).
# --all — не глядя на свободное место; --dry-run — показать размеры, ничего не удалять.
# Удаляет то, что cargo соберёт заново: build, deps, incremental, .fingerprint. Готовые программы и любые другие файлы
# в target остаются. Сначала — то, что дольше не собирали; собранное за последний час не трогает: сборка может идти.
set -euo pipefail

min=${MIN_FREE_GB:-20}
goal=${GOAL_FREE_GB:-40}
mode=auto
case "${1:-}" in
  --dry-run) mode=dry; shift ;;
  --all) mode=all; shift ;;
esac
[ $# -gt 0 ] || { echo "Нужна хотя бы одна папка: clean-cache.sh [--dry-run | --all] <папка>..." >&2; exit 2; }

free_gb() { df -Pk "$1" | awk '{ for (i = 2; i <= NF; i++) if ($i ~ /^[0-9]+%$/) print int($(i-1) / 1048576) }'; }

# Папки профилей cargo (target/debug, target/<платформа>/release…): в них лежит .cargo-lock, а выше — метка кэша CACHEDIR.TAG.
profiles() {
  find "$1" \( -name .git -o -name node_modules -o -name .venv -o -name deps -o -name incremental -o -name .fingerprint \
    -o -path '*/debug/build' -o -path '*/release/build' \) -prune -o -type f -name .cargo-lock -print 2>/dev/null |
  while IFS= read -r lock; do
    p=${lock%/.cargo-lock}
    [ -f "$p/../CACHEDIR.TAG" ] || [ -f "$p/../../CACHEDIR.TAG" ] || continue
    for d in build deps incremental .fingerprint; do
      if [ -d "$p/$d" ]; then echo "$p"; break; fi
    done
  done
}

touched_within() { [ -n "$(find "$1" -maxdepth 4 -mmin "-$2" 2>/dev/null | head -n 1)" ]; }

for root in "$@"; do
  [ -d "$root" ] || { echo "Нет папки: $root"; continue; }
  before=$(free_gb "$root")
  if [ $mode = auto ] && [ "$before" -ge "$min" ]; then
    echo "$root: свободно $before ГБ, чистить не нужно (порог $min)"
    continue
  fi
  list=$(profiles "$root")
  if [ -z "$list" ]; then echo "$root: свободно $before ГБ, кэша сборок нет"; continue; fi

  if [ $mode = dry ]; then
    echo "$root: свободно $before ГБ. Кэш сборок:"
    while IFS= read -r p; do
      kb=0
      for d in build deps incremental .fingerprint; do
        if [ -d "$p/$d" ]; then kb=$((kb + $(du -sk "$p/$d" 2>/dev/null | cut -f1))); fi
      done
      note=""; if touched_within "$p" 60; then note="  (свежее часа, не трогаем)"; fi
      printf '%7d МБ  %s%s\n' $((kb / 1024)) "$p" "$note"
    done <<< "$list" | sort -rn
    continue
  fi

  for age in 20160 4320 1440 60; do # не собирали 14 дней, 3 дня, сутки, час
    while IFS= read -r p; do
      if [ $mode = auto ] && [ "$(free_gb "$root")" -ge "$goal" ]; then break 2; fi
      [ -d "$p/build" ] || [ -d "$p/deps" ] || [ -d "$p/incremental" ] || [ -d "$p/.fingerprint" ] || continue
      if touched_within "$p" "$age"; then continue; fi
      # Windows не даёт удалить файл, который открыт: остальное уйдёт, а про этот скажем
      if rm -rf -- "${p:?}/build" "${p:?}/deps" "${p:?}/incremental" "${p:?}/.fingerprint" 2>/dev/null
      then echo "очищено: $p"; else echo "часть файлов занята: $p"; fi
    done <<< "$list"
  done
  after=$(free_gb "$root")
  echo "$root: было свободно $before ГБ, стало $after ГБ"
  if [ "$after" -lt "$min" ]; then echo "ВНИМАНИЕ: всё ещё меньше $min ГБ. Остальное место занимает не старый кэш сборок."; fi
done
