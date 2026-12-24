#!/usr/bin/env bash
# Проверка clean-cache.sh на выдуманных папках: bash skills/clean-cache/test.sh
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d); trap 'rm -rf "${t:?}"' EXIT
root="$t/Мои проекты"

target() { # <папка target> <профиль> <old|new>
  mkdir -p "$1/$2"/{build/a/b,deps,incremental/x,.fingerprint/y}
  touch "$1/CACHEDIR.TAG" "$1/$2/.cargo-lock" "$1/$2/deps/a.rlib" "$1/$2/app.exe" "$1/shot.png"
  if [ "$3" = old ]; then find "$1/$2" -exec touch -t 202001010000 {} +; fi
}
reset() {
  rm -rf "${root:?}"
  target "$root/old app/target" release old
  target "$root/old app/target/x86_64-unknown-linux-gnu" release old; rm "$root/old app/target/x86_64-unknown-linux-gnu/CACHEDIR.TAG"
  target "$root/fresh/target" debug new
  target "$root/no-tag/target" release old; rm "$root/no-tag/target/CACHEDIR.TAG"
}
ok() { if eval "$2"; then echo "ok   $1"; else echo "СБОЙ $1"; exit 1; fi; }
run() { bash "$here/clean-cache.sh" "$@" > "$t/out" 2>&1; }

reset; MIN_FREE_GB=0 run "$root"
ok "места хватает — ничего не удалено" '[ -d "$root/old app/target/release/deps" ]'

reset; run --dry-run "$root"
ok "--dry-run ничего не удаляет" '[ -d "$root/old app/target/release/deps" ]'
ok "--dry-run показывает папки" 'grep -q "old app/target/release" "$t/out"'

reset; MIN_FREE_GB=999999 GOAL_FREE_GB=999999 run "$root"
ok "мало места — старый кэш удалён" '[ ! -e "$root/old app/target/release/deps" ] && [ ! -e "$root/old app/target/release/build" ]'
ok "и у сборки под другую платформу" '[ ! -e "$root/old app/target/x86_64-unknown-linux-gnu/release/deps" ]'
ok "программа и снимок остались" '[ -f "$root/old app/target/release/app.exe" ] && [ -f "$root/old app/target/shot.png" ]'
ok "свежая сборка не тронута" '[ -d "$root/fresh/target/debug/deps" ]'
ok "папка target без метки кэша не тронута" '[ -d "$root/no-tag/target/release/deps" ]'
ok "сказано, что места всё ещё мало" 'grep -q "ВНИМАНИЕ" "$t/out"'

reset; MIN_FREE_GB=999999 GOAL_FREE_GB=0 run "$root"
ok "цель достигнута — остановился" '[ -d "$root/old app/target/release/deps" ]'

reset; MIN_FREE_GB=0 run --all "$root"
ok "--all чистит и при свободном диске" '[ ! -e "$root/old app/target/release/deps" ] && [ -d "$root/fresh/target/debug/deps" ]'
