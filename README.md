# AsmLucentTB

[Русский](#ru) · [English](#en) · [Windows build](https://github.com/trembl-gg/AsmLucentTB/actions/workflows/build.yml)

Портативная утилита для оформления панели задач Windows x64. / A portable Windows x64 taskbar styling utility.

<img src="docs/tray-ru.jpg" width="332" alt="Меню AsmLucentTB в трее / AsmLucentTB notification area menu">

<a name="ru"></a>

## Русский

AsmLucentTB написан на x86-64 Assembly (FASM). Это один EXE без установщика, .NET и XAML. Меню в области уведомлений доступно на русском и английском.

### Скачать и запустить

[Скачать AsmLucentTB.exe для Windows x64](https://github.com/trembl-gg/AsmLucentTB/releases/latest/download/AsmLucentTB.exe) · [История выпусков](https://github.com/trembl-gg/AsmLucentTB/releases)


Запустите `AsmLucentTB.exe` из папки, куда можно записывать файлы: рядом создаётся `AsmLucentTB.cfg`. Откройте значок AsmLucentTB в области уведомлений или выполните `.\AsmLucentTB.exe --menu` в PowerShell. Подменю открываются при наведении или клавишей **→**. Запуск с Windows можно включить и отключить в том же меню. Значок остаётся в области уведомлений до выхода через «Закрыть».

### Оформление и настройки

- Пять эффектов: обычный (`normal`), непрозрачный (`opaque`), прозрачный (`clear`), размытие (`blur`) и акрил (`acrylic`).
- Профили для рабочего стола, видимых и развёрнутых окон, «Пуска», поиска, представления задач, экономии заряда и Aero Peek.
- Импорт и экспорт `.cfg` и частичный импорт `settings.json` из TranslucentTB. Исходный JSON не перезаписывается. Все параметры описаны в [справочнике конфигурации](docs/configuration.md).

Это независимая утилита, а не полная замена TranslucentTB. AsmLucentTB не завершает TranslucentTB и не трогает его автозагрузку; лучше не запускать их одновременно. Предпросмотра оттенка в реальном времени нет. Радиус размытия импортируется, но не применяется. Внешний вид эффектов зависит от версии Explorer. На Windows 10 21H2 (19044) проверены меню и видимость движущегося окна за панелями задач двух мониторов. Windows 11 не проверялась.

### Собрать из исходников

Распакуйте [FASM для Windows](https://flatassembler.net/download.php) так, чтобы папка `INCLUDE` с `WIN64A.INC` лежала рядом с `fasm.exe`. CI использует FASM 1.73.35. В PowerShell из корня репозитория:

~~~powershell
$env:FASM_DIR = 'C:\Tools\FASM' # Укажите путь к своей папке FASM
cmd /c build.bat --ci
.\tests\smoke.ps1
~~~

Результат: `build\AsmLucentTB.exe`. Если `FASM_DIR` не задан, скрипт ищет FASM в `C:\Tools\FASM`. Smoke-тесты проверяют чтение CFG, запуск всех пяти режимов, перенос JSON и повторный запуск; они не проверяют внешний вид меню и эффектов. Актуальные исходники находятся в [src/](src/), старые снимки — в [legacy/](legacy/).

<a name="en"></a>

## English

AsmLucentTB is written in x86-64 assembly with FASM. It runs as a single EXE with no installer, .NET or XAML. The notification area menu is available in English and Russian.

### Download and run

[Download AsmLucentTB.exe for Windows x64](https://github.com/trembl-gg/AsmLucentTB/releases/latest/download/AsmLucentTB.exe) · [Release history](https://github.com/trembl-gg/AsmLucentTB/releases)


Run `AsmLucentTB.exe` from a writable folder: the app creates `AsmLucentTB.cfg` next to it. Open the AsmLucentTB icon in the notification area, or run `.\AsmLucentTB.exe --menu` in PowerShell. Hover over submenus or press **→** to open them. Use the same menu to turn Windows startup on or off. The icon stays in the notification area until you choose **Exit**.

### Appearance and settings

- Five effects: `normal`, `opaque`, `clear`, `blur`, and `acrylic`.
- Profiles for the desktop, visible and maximized windows, Start, Search, Task View, Battery Saver, and Aero Peek.
- Import or export `.cfg` settings, or import supported fields from a TranslucentTB `settings.json`. The original JSON is not overwritten. See the [configuration reference (Russian)](docs/configuration.md) for all settings.

AsmLucentTB is an independent utility, not a full replacement for TranslucentTB. It neither stops TranslucentTB nor changes its startup settings; run only one at a time. There is no live tint preview. Blur radius is imported but not applied. The actual appearance depends on the Explorer version. The menu and visibility of a moving window behind both taskbars were checked on a dual-monitor Windows 10 21H2 (19044) system. Windows 11 remains untested.

### Build from source

Extract [FASM for Windows](https://flatassembler.net/download.php) with its `INCLUDE` folder and `WIN64A.INC` next to `fasm.exe`. CI uses FASM 1.73.35. From the repository root in PowerShell:

~~~powershell
$env:FASM_DIR = 'C:\Tools\FASM' # Replace with your FASM directory
cmd /c build.bat --ci
.\tests\smoke.ps1
~~~

The output is `build\AsmLucentTB.exe`. If `FASM_DIR` is unset, the script looks in `C:\Tools\FASM`. The smoke tests cover CFG loading, startup in all five modes, JSON migration, and restarting with the migrated CFG. They do not check how the menu or effects look. The maintained source is in [src/](src/); archived snapshots are in [legacy/](legacy/).

## Память / Memory

Контрольный замер сборки `46f00bb` на Windows 10 21H2 x64 (`Win32_PerfFormattedData_PerfProc_Process`). Это прошлый замер, не результат для текущей сборки. / Historical measurement for build `46f00bb` on Windows 10 21H2 x64, not a benchmark of the current build.

| Сценарий / Scenario | Частный / Private working set | Общий / Total working set |
| --- | ---: | ---: |
| Фон после проверки обновлений / Idle after update check | 2.45 MiB | 12.23 MiB |
| Открыто меню / Menu open | 2.91 MiB | 17.07 MiB |
| После выбора эффекта / After choosing an effect | 2.98 MiB | 17.56 MiB |

Общий набор включает разделяемые страницы DLL. / The total includes shared DLL pages. Compare the same metric under the same conditions.
