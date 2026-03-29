# eXpress Messenger для NixOS

Пакет для установки мессенджера **eXpress** на NixOS через механизм flake.

## О eXpress

eXpress — российский мессенджер для корпоративной коммуникации.

## Требования

- NixOS с поддержкой flake
- Архитектура: `x86_64-linux`

## Установка

### Через flake в configuration.nix (рекомендуется)

```nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/";
  inputs.express-messenger.url = "github:spiage/express-messenger";
  inputs.express-messenger.inputs.nixpkgs.follows = "nixpkgs";
}
```

```nix
{ config, pkgs, inputs, ... }:
{
  environment.systemPackages = with pkgs; [
    inputs.express-messenger.packages.${pkgs.system}.default
  ];
}
```

Затем выполните:

```bash
sudo nixos-rebuild switch
```

### Локальная сборка и установка в профиль

```bash
# Клонирование
git clone https://github.com/spiage/express-messenger.git
cd express-messenger

# Сборка и установка
nix build
nix profile install .

# Запуск
express
```

### Одноразовый запуск

```bash
nix run github:spiage/express-messenger
```

## Структура проекта

```text
express-messenger/
├── flake.nix              # Определение Nix flake
├── README.md              # Документация
├── .gitignore             # Игнорируемые файлы
└── scripts/
    └── update-version.sh  # Скрипт обновления версии
```

## Особенности сборки

- **Версия:** 3.60.30 (сборка 52770)
- **Источник:** официальный DEB-пакет
- **Electron** с полной поддержкой системных библиотек
- **Системные библиотеки:** GLib, GTK3, X11, Wayland используются из Nixpkgs

## Обновление версии

### Автоматически (рекомендуется)

Скрипт автоматически определит последнюю версию из репозитория, скачает файл, вычислит хеш и обновит flake.nix:

```bash
./scripts/update-version.sh
```

Скрипт не требует прав root и работает напрямую с индексом репозитория.

После выполнения проверьте изменения и закоммитьте:

```bash
git diff flake.nix
git commit -am "Update eXpress to <версия>"
```

### Вручную

1. Скачайте новый DEB-файл
2. Получите хеш:

   ```bash
   nix hash file --sri /путь/к/eXpress_<версия>.deb
   ```

3. Обновите `version`, `debFile` и `srcHash` в `flake.nix`

## Решение проблем

### Приложение не запускается

Проверьте наличие необходимых зависимостей:

```bash
nix build --print-build-logs
```

### Проблемы с иконкой

Иконка устанавливается в `$out/share/icons/hicolor` и автоматически прописывается в `.desktop` файл.

### Ошибки библиотек

Пакет использует `autoPatchelfHook` для автоматической настройки RPATH в ELF-бинарниках.

## Лицензия

eXpress — проприетарное ПО. Данный flake предоставляет способ упаковки официального DEB-пакета для NixOS.

## Ссылки

- [Официальный сайт](https://express.ms)
- [NixOS Wiki](https://nixos.wiki)
