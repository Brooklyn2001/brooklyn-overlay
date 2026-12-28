#!/bin/bash
set -euo pipefail

REPO_DIR="/var/db/repos/brooklyn/www-client/yandex-browser"
H="https"
D="repo.yandex.ru"
INDEX_URL="${H}://${D}/yandex-browser/deb/dists/stable/main/binary-amd64/Packages"

PKG_PATH=$(curl -fsSL "$INDEX_URL" | awk '/^Filename:/{print $2}' | tail -n 1)
[[ -z "$PKG_PATH" ]] && { logger -t update-yandex-browser "Ошибка получения списка пакетов"; exit 1; }

NEW_PV=$(echo "$PKG_PATH" | sed -E 's/.*_([0-9.]+)-[0-9]+_amd64\.deb/\1/')
[[ -z "$NEW_PV" ]] && { logger -t update-yandex-browser "Ошибка парсинга версии из $PKG_PATH"; exit 1; }

cd "$REPO_DIR"
TARGET_EBUILD="yandex-browser-${NEW_PV}.ebuild"
[[ -f "$TARGET_EBUILD" ]] && exit 0

LATEST_EBUILD=$(ls -1 yandex-browser-*.ebuild 2>/dev/null | sort -V | tail -n 1)
[[ -z "$LATEST_EBUILD" ]] && { logger -t update-yandex-browser "Не найден шаблонный ebuild"; exit 1; }

cp "$LATEST_EBUILD" "$TARGET_EBUILD"
if ebuild "$TARGET_EBUILD" manifest >/dev/null 2>&1; then
    ls -1 yandex-browser-*.ebuild | sort -V | head -n -2 | xargs -r rm -f
    ebuild "$TARGET_EBUILD" manifest >/dev/null 2>&1
    logger -t update-yandex-browser "Подготовлена новая версия Яндекс Браузера: ${NEW_PV}"
else
    rm -f "$TARGET_EBUILD"
    logger -t update-yandex-browser "Ошибка генерации Manifest для ${NEW_PV}"
    exit 1
fi
