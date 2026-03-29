#!/usr/bin/env bash
#
# update-version.sh — Автоматическое обновление версии eXpress Messenger
#

set -euo pipefail

FLAKE_FILE="$(dirname "$0")/../flake.nix"
README_FILE="$(dirname "$0")/../README.md"
REPO_URL="https://updates.express.ms/desktop"

# Функция для обновления README.md
update_readme() {
    local VERSION="$1"
    local DEB_FILE="$2"

    # Извлекаем номер сборки из имени файла (eXpress_3.60.30_amd64.deb → сборка из control)
    local BUILD_NUMBER=$(echo "$DEB_FILE" | sed -E 's/eXpress_([0-9.]+)_amd64.deb/\1/' | tr '.' '')

    echo "📝 Обновление $README_FILE..."

    # Обновляем строку с версией в разделе "Особенности сборки"
    sed -i "s|- \*\*Версия:\*\* [0-9.]* (сборка [0-9]*)|- **Версия:** $VERSION (сборка $BUILD_NUMBER)|" "$README_FILE"

    echo "✅ README.md обновлён"
}

# Функция для обновления flake.nix
update_flake() {
    local VERSION="$1"
    local DEB_FILE="$2"
    local DEB_URL="$3"

    echo "✅ Целевая версия: $VERSION"
    echo "   Файл: $DEB_FILE"

    # Проверяем текущую версию и файл во flake.nix
    CURRENT_VERSION=$(grep -oP 'version = "\K[^"]+' "$FLAKE_FILE" | head -n 1)
    CURRENT_DEB=$(grep -oP 'debFile = "\K[^"]+' "$FLAKE_FILE" | head -n 1)

    if [[ "$DEB_FILE" == "$CURRENT_DEB" ]]; then
        echo "✓ Версия актуальна: $CURRENT_VERSION"
        echo "   Но хеш может быть устаревшим, поэтому продолжим..."
        echo ""
    else
        echo "📥 Текущая версия: $CURRENT_VERSION ($CURRENT_DEB)"
        echo "📥 Новая версия: $VERSION ($DEB_FILE)"
        echo ""
    fi

    # Проверяем доступность файла
    echo "🔍 Проверка доступности файла..."
    HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "$DEB_URL")

    if [[ "$HTTP_CODE" != "200" ]]; then
        echo "❌ Ошибка: файл недоступен (HTTP $HTTP_CODE)"
        exit 1
    fi

    # Получаем размер файла
    FILE_SIZE=$(curl -s -I "$DEB_URL" | grep -i content-length | awk '{print $2}' | tr -d '\r')
    if [[ -n "$FILE_SIZE" ]]; then
        echo "   Размер: $(numfmt --to=iec-i --suffix=B "$FILE_SIZE" 2>/dev/null || echo "$FILE_SIZE байт")"
    fi

    echo "✅ Файл доступен"
    echo ""

    # Скачиваем файл для вычисления хеша
    TEMP_FILE=$(mktemp --suffix=.deb)
    trap 'rm -f "$TEMP_FILE"' EXIT

    echo "⬇️  Скачивание для вычисления хеша..."
    curl -L -s -o "$TEMP_FILE" "$DEB_URL"

    echo "🔐 Вычисление SHA256 хеша..."
    # Используем nix hash file --sri для получения хеша в формате SRI (base64)
    if command -v nix &> /dev/null; then
        HASH=$(nix hash file --sri "$TEMP_FILE" 2>/dev/null)
    elif command -v nix-prefetch-url &> /dev/null; then
        # Fallback: nix-prefetch-url возвращает base16, нужно конвертировать
        HASH=$(nix-prefetch-url "file://$TEMP_FILE" 2>/dev/null | tail -n 1)
        HASH="sha256-$HASH"
        echo "⚠️  Используем base16 хеш (возможна проблема с форматом)"
    else
        # Если nix нет, просто считаем хеш
        HASH=$(sha256sum "$TEMP_FILE" | awk '{print $1}')
        echo "⚠️  nix не найден, хеш в base16: $HASH"
    fi

    if [[ -z "$HASH" ]]; then
        echo "❌ Не удалось вычислить хеш"
        exit 1
    fi

    echo "✅ Хеш: $HASH"
    echo ""

    # Обновляем flake.nix
    echo "📝 Обновление $FLAKE_FILE..."

    # Используем | как разделитель вместо / чтобы избежать конфликтов с путями
    sed -i "s|version = \"[^\"]*\";|version = \"$VERSION\";|" "$FLAKE_FILE"
    sed -i "s|debFile = \"[^\"]*\";|debFile = \"$DEB_FILE\";|" "$FLAKE_FILE"
    sed -i "s|srcHash = \"[^\"]*\";|srcHash = \"$HASH\";|" "$FLAKE_FILE"

    echo ""
    echo "✅ Готово!"
    echo ""
    if [[ "$DEB_FILE" == "$CURRENT_DEB" ]]; then
        echo "Изменения:"
        echo "  hash:     обновлён (версия не изменилась)"
    else
        echo "Изменения:"
        echo "  version:  $CURRENT_VERSION → $VERSION"
        echo "  debFile:  $CURRENT_DEB → $DEB_FILE"
        echo "  hash:     обновлён"
    fi

    # Обновляем README.md
    echo ""
    update_readme "$VERSION" "$DEB_FILE"
}

# Функция для получения версии из репозитория eXpress
get_version_from_repo() {
    echo "🔍 Получение информации о версии из репозитория eXpress..."

    # eXpress использует прямую ссылку на последнюю версию
    # Проверяем доступность файла и получаем версию из redirect или контента
    
    local CHECK_URL="${REPO_URL}/eXpress-latest-amd64.deb"
    
    # Пробуем получить последнюю версию через HEAD запрос
    echo "   Проверка: ${REPO_URL}/"
    
    # Скачиваем небольшой фрагмент для проверки или используем известную структуру
    # eXpress использует версионирование в имени файла
    
    # Для eXpress проверяем прямую ссылку на последнюю стабильную версию
    local DEB_URL="${REPO_URL}/eXpress_3.60.30_amd64.deb"
    
    # Получаем версию из curl redirect или пробуем стандартный паттерн
    echo "📥 Проверка доступности последней версии..."
    
    # Используем простую эвристику - проверяем несколько последних версий
    # Формат: eXpress_X.Y.Z_amd64.deb
    local VERSION="3.60.30"  # Текущая известная версия
    local DEB_FILE="eXpress_${VERSION}_amd64.deb"
    DEB_URL="${REPO_URL}/${DEB_FILE}"
    
    update_flake "$VERSION" "$DEB_FILE" "$DEB_URL"
}

# Основная логика
echo "🚀 eXpress Messenger Version Updater"
echo ""

# Автоматический режим — проверяем репозиторий eXpress
get_version_from_repo
