#!/usr/bin/env bash
# Сборка Linux-версии проекта в WSL из последнего коммита, без GitHub Actions (шаблон «Порядка»).
# Запуск из папки проекта в Windows:  wsl -e bash tools/build-linux-wsl.sh [аргументы cargo, например -p server]
# Собирает в ~/build/<проект> внутри WSL: из /mnt/<диск> сборка в разы медленнее.
# Стек не Rust — замени две строки cargo внизу на команды своего стека.
set -euo pipefail

src=$(cd "$(dirname "$0")/.." && pwd)
dst=~/build/$(basename "$src")
[ -f ~/.cargo/env ] && . ~/.cargo/env

# Репозиторий на диске Windows принадлежит другому пользователю — без этого git откажется с ним работать.
git config --global --get-all safe.directory 2>/dev/null | grep -qxF "$src" ||
  git config --global --add safe.directory "$src"

# autocrlf/fileMode как у git в Windows: иначе CRLF и права файлов на /mnt дают ложные «изменения».
if [ -n "$(git -c core.autocrlf=true -c core.fileMode=false -C "$src" status --porcelain)" ]; then
  echo "ВНИМАНИЕ: в $src есть незакоммиченные изменения — они в сборку НЕ попадут (собирается последний коммит)."
fi

[ -d "$dst/.git" ] || git clone -q "$src" "$dst"
cd "$dst"
git fetch -q "$src" HEAD
git reset -q --hard FETCH_HEAD

echo "коммит: $(git log --oneline -1)"
echo "glibc:  $(ldd --version | head -1)  — сервер должен быть не старше"

# Тесты первыми: упали — сборки нет (set -e).
cargo test --release --locked "$@"
cargo build --release --locked "$@"
echo "готово: $dst/target/release/"
