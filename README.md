# brooklyn — Gentoo Overlay

Персональный оверлей для Gentoo Linux с актуальными ebuild-пакетами.

## Подключение оверлея

### Способ 1: Через `eselect-repository` (рекомендуемый)

1. Установите `app-eselect/eselect-repository`, если он ещё не установлен:
   ```bash
   sudo emerge --ask app-eselect/eselect-repository
   ```

2. Добавьте и синхронизируйте репозиторий:
   ```bash
   sudo eselect repository add brooklyn git https://github.com/Brooklyn2001/brooklyn-overlay.git
   sudo emaint sync -r brooklyn
   ```

### Способ 2: Вручную через `repos.conf`

1. Создайте конфигурационный файл `/etc/portage/repos.conf/brooklyn.conf`:
   ```ini
   [brooklyn]
   location = /var/db/repos/brooklyn
   sync-type = git
   sync-uri = https://github.com/Brooklyn2001/brooklyn-overlay.git
   auto-sync = yes
   ```

2. Выполните синхронизацию:
   ```bash
   sudo emaint sync -r brooklyn
   ```

## Примечания

* Для некоторых пакетов (например, `dev-util/qwen-code`) могут потребоваться зависимости из оверлея `FireBurn`:
  ```bash
  sudo eselect repository enable FireBurn
  sudo emaint sync -r FireBurn
  ```
