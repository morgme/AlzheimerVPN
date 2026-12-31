# AlzheimerVPN для Android и Windows

[Windows x64 · 1.0.4 — установка, ограничения и сборка](WINDOWS.md)

Неофициальный форк [AmneziaVPN 5.1.1.10](https://github.com/amnezia-vpn/amnezia-client/tree/5.1.1.10). Разработчики форка — [@morgme](https://t.me/morgme) и [@pwsanhez_xd](https://t.me/pwsanhez_xd).

[Канал обновлений AlzheimerVPN](https://t.me/AlzheimerVPN)

Пакет Android — `org.alzheimervpn.android`. Данные официального приложения остаются отдельно. Интерфейс реализован на Qt Quick в стиле Material Design 3 Expressive.

## Android 2218 Beta и Windows 1.0.4

Добавлены защита от повторного обновления, кэш сведений о подписке на 60 секунд и пауза при ответе 429. [Сравнение с оригиналом и ограничения](tests/api_traffic/README.md).

## Android 2216 Beta и Windows 1.0.3

В обеих версиях обновлены расчёт задержки, статистика сессий и импорт флагов. В Android из журнала Activity убраны пути к файлам и подробности ошибок конфигурации.

Elixir, OCaml и SPARK (Ada) используются для генерации и проверки правил. Клиенты выполняют их на Kotlin и C++.

Для сверки выполните `elixir common/session_policy/generate.exs` с установленными OCaml и GNAT.

## Бета 2211 и 2212

У кнопки VPN теперь один вращающийся индикатор на время подключения. Появление задержки не сдвигает статус. Добавлены короткие переходы при выборе вкладки, протокола и группы статистики. Чтобы убрать движение, включите «Меньше движения». Панель сервера и навигация получили разные фоны и разделитель.

## Изменения в 2210

При выборе своего флага черновик редактора передаётся Android для сохранения вместе с состоянием окна. После возврата открывается новый экземпляр редактора. Отмена выбора и ошибка чтения сохраняют введённый текст. Нажмите «Сохранить локально», чтобы применить изменения.

## Изменения в 2208

Статистика VPN находится под выбором темы. Главная и настройки сохраняются между переключениями вкладок. Сводка загружается в фоне, а на скрытой главной приостанавливаются анимации подключения.

Редактор локации сохраняет черновик при переходе к системному выбору изображения. После возврата проверьте миниатюру и нажмите «Сохранить локально». При отмене можно продолжить редактирование.

## Функции версии 2206

На главном экране кнопка с круговой стрелкой открывает обновление данных подписки и перезагрузку конфигурации API. Перезагрузка параметров подключения требует отключения VPN и подтверждения. Обновление данных подписки запрашивает список стран, устройства и срок действия.

В настройках появилась разбивка по исходным локациям и протоколам. Сервис учитывает время между подключением и отключением, включая фоновые сеансы, и сохраняет промежуточный результат раз в минуту. При принудительной остановке возможна потеря последней неполной минуты. В старых версиях разбивки не было. Их сеансы входят в общее время. Статистика хранится на устройстве и не содержит ключей или адресов серверов.

«Сбросить все правки» в настройках удаляет названия локаций, города, фото и флаги для всех подписок и пользовательские флаги серверов. Имена профилей, настройки сети, статистика и темы остаются без изменений.

В настройках можно выбрать светлую тему и уменьшить движение. Если в Android отключены анимации, главная кнопка также перестаёт вращаться.

На главном экране волнистая кнопка управляет подключением в одно касание. Рядом видны состояние VPN, таймер и раздельное туннелирование. В настройках приложения доступны Amnezia Dark, четыре цветовых варианта и системный оттенок Monet на Android 12 и новее.

Для Premium нажмите карандаш справа от локации на главном экране или в строке списка локаций. Измените название, город, выберите флаг или картинку через системный выбор файлов Android (форматы зависят от устройства) и нажмите «Сохранить локально». Приложение хранит уменьшенную копию картинки. Поиск учитывает исходное и локальное названия и город. «Сбросить» возвращает исходные данные только для выбранной локации этой подписки. При подключении используются исходные данные сервиса.

Фиолетовая тема использует сливовый фон. При подключении расходятся кольца, а после подключения кнопка заполняется цветом. По нажатию на название страны открывается список с поиском и избранным.

При переименовании сервера можно выбрать флаг. Он служит меткой и не меняет страну выхода. Для Premium список стран и протоколов, включая AmneziaWG и VLESS, определяет сервис. Импорт сторонних профилей сохранён.

### Измерение задержки

На главном экране откройте панель настроек и включите «Измерять задержку». При активном VPN клиент обращается к www.gstatic.com через сеть VPN. Получатель видит адрес выхода. По умолчанию измерение выключено. В открытом приложении следующий замер выполняется примерно через минуту после успеха или через 15 секунд после ошибки. Можно запросить повтор вручную.

Для AmneziaWG и WireGuard по умолчанию измеряется медиана времени установки трёх TCP-соединений с портом 443. Разрешение доменного имени происходит до замера. При отключении режима TCP, а также для VLESS используется HTTPS с прогревом и медианой времени ответа на три запроса HEAD по пути /generate_204. Оба метода показывают задержку до внешнего узла через туннель. Она может отличаться от ICMP до VPN-сервера и от задержки до игровых серверов. Переименование страны не меняет маршрут.

Показания хранятся в памяти до остановки измерений. Время подключения и количество сеансов остаются на устройстве. Регулярных фоновых тестов DNS больше нет. Для запуска тестов на подменённых объектах Android в подготовленной среде выполните `./deploy/tests/run-latency.ps1` из корня проекта.

### Защита

Kill Switch открывает настройки VPN в Android. После проверки подключения выберите AlzheimerVPN, включите постоянную VPN и блокировку соединений без VPN. При блокировке приложения, исключённые из туннеля, могут потерять доступ к сети.

## Локальная сборка Windows

На подготовленном компьютере откройте PowerShell в корне репозитория и запустите `./deploy/build-alzheimer.ps1`. Сценарий использует соседние папки tools и MinGit, Qt 6.10.3, NDK r27c, Android SDK 36, JDK 17 и Python 3.12. Для обязательной проверки наличия обоих списков поиска шлюза Premium V2 передайте `-RequirePremium`. При смене конфигурации шлюза запускайте сборку с повторным конфигурированием CMake.

Параметр `-Android11` дополнительно создаёт AlzheimerVPN-Android11-arm64-v8a.apk (2218) с minSdk 30. В этом варианте библиотеки AmneziaWG для ARM64 (libwg-go.so, libwg.so, libwg-quick.so) берутся из официального пакета AmneziaVPN 5.1.1.10 Android 11+. Сохраните исходный APK в tools/verified-upstream.apk. Сценарий проверяет SHA-256 перед копированием библиотек в отдельное дерево сборки. Сборка для Android 9+ (2211) использует зависимости Conan.

Результат обычной сборки — AlzheimerVPN-arm64-v8a.apk в родительской папке. Для локального тестирования используется отдельное хранилище tools/alzheimer-debug.jks со стандартным отладочным паролем. Для публикации потребуется собственный защищённый ключ подписи. Вариант OSS ориентирован на Android 9 и новее.

### Кандидат для распространения

Первоначальная локальная сборка подписана тестовым ключом для обновления поверх тестовой версии 2202. Сборка 2212 с отдельной подписью выпускается командой `./deploy/sign-alzheimer.ps1` после `./deploy/build-alzheimer.ps1 -Android11 -RequirePremium`. Параметр `-Initialize` нужен только при создании новой подписи на чистой машине. Последующие версии подписывайте тем же ключом. Не распространяйте папку tools. Пароль от release.p12 в tools/alzheimer-signing защищён Windows DPAPI текущего профиля. До публикации сделайте защищённую резервную копию ключа с доступным для восстановления паролем в собственном хранилище.

Для проверки перед публикацией используйте отдельное устройство или эмулятор ARM64 без тестового пакета. Подпись релиза несовместима с тестовой установкой. Удаление приложения стирает локальные профили.

1. Подключите действующую подписку, проверьте смену страны, AmneziaWG и VLESS при наличии.
2. Сравните оригинал и форк на одной сети, стране и протоколе. Сделайте по три серии одинаковых HTTPS-запросов к одному сайту из одного браузера или клиента. Чередуйте приложения. Сравните медиану и 95-й процентиль, число ошибок и время до первого успешного запроса. Повторите с включённым индикатором и без него.
3. Проверьте уход в фон, смену Wi-Fi на мобильную сеть, блокировку экрана, восстановление и раздельное туннелирование. Отдельно проверьте системную блокировку трафика без VPN.
4. Для распространения приложите соответствующие исходники, условия лицензий и проверьте доступность исходников включённых зависимостей.

## Сборка для ARM64

Для Linux понадобятся Git, JDK 17, Android SDK 36 с Build Tools 36.0.0, NDK 27.0.11718014, CMake 3.25+, Ninja, Conan 2.28.0 и Qt 6.10.3 для рабочего стола и android_arm64_v8a с qtremoteobjects, qt5compat, qtimageformats и qtshadertools. Задайте ANDROID_HOME, ANDROID_NDK_ROOT и QT_ROOT_PATH. В корне репозитория выполните

```bash
git submodule update --init --recursive
bash deploy/build.sh -t android --abi arm64-v8a
```

## Amnezia Premium

Штатные импорт, выбор страны и протокола, получение сведений о подписке и подключение сохранены. Совместимость с действующей подпиской пока не подтверждена. Для проверки используйте параметры шлюза, предоставленные оператором сервиса, через переменные окружения сборки. Не добавляйте ключи подписчиков в исходники и журналы.

```bash
REQUIRE_PREMIUM=1 bash deploy/build.sh -t android --abi arm64-v8a
```

Для Linux задайте PROD_S3_ENDPOINT и FALLBACK_S3_ENDPOINT до запуска сборки. Проверка требует оба списка. Для устаревших ссылок V1 отдельно нужен PREM_V1_ENDPOINT. Она не проверяет действительность значений или доступ к сервису. Без REQUIRE_PREMIUM неполный набор вызывает предупреждение. Вариант OSS не включает покупки Google Play.

На устройстве с тестовой подпиской проверьте импорт через ключ и QR, сведения о сроке действия, выбор страны и доступного протокола, подключение и отключение, повторное подключение после перезапуска. Проверьте сообщение при недействительном ключе и отсутствие конфликтов с установленным оригиналом.

---

## Публичный ключ шлюза Android

Если переменная PROD_AGW_PUBLIC_KEY_B64 пуста, Android использует публичный ключ рабочего шлюза в `client/core/repositories/agwProductionPublicKey.h`. Источник — [подписанная сборка AmneziaVPN 5.1.1.10 для Android 11+ ARM64](https://github.com/amnezia-vpn/amnezia-client/releases/tag/5.1.1.10). SHA-256 исходного APK равен `35a7f15db595db2c4a5adb67a5dfd9f0c5a3a84feb55c53df8feaf57139066a9`. SHA-256 публичного PEM равен `8c470f207d071799be894e5562a171da73400268a195a32106e7fd56fe30bc36`. При ротации ключа обновите его из доверенного источника и пересоберите приложение. Для тестовой среды используется отдельная конфигурация.

В Windows сценарий deploy/android_gateway.py проверяет SHA-256 исходного пакета и обоих списков публичных HTTPS-адресов поиска шлюза. Из tools/verified-upstream.apk подставляются только отсутствующие списки. В сборках 2211 и 2212 используются четыре основных источника и три резервных. Старые ссылки V1 отдельно не настроены.

[Ошибка 1103](https://docs.amnezia.org/ru/troubleshooting/error-codes/) может означать тайм-аут. Если она повторяется, укажите этап, время ожидания и тип сети. Для диагностики не публикуйте ключ подписки, QR-код или конфигурацию.

## Подключение по файлу и Android 17

На GrapheneOS разрешение «Сеть» настраивается отдельно для AlzheimerVPN в параметрах приложения. На Android 17 при запуске AmneziaWG и смене сети клиент пытается привязать защищённые сокеты к используемой физической сети. При недоступности привязки используется системная маршрутизация. Подтверждённое рукопожатие обозначает связь с VPN-сервером. Оно не проверяет DNS или доступ к сайтам.

Для проверки на устройстве используйте один профиль по очереди, сначала на Wi-Fi, затем на мобильной сети. После смены сети проверьте загрузку сайта и статистику входящего трафика. Не передавайте личный конфиг или содержимое ключа.

## Подключение без управления подпиской

Для отдельной локации можно выпустить персональный файл AmneziaWG в официальном клиенте и импортировать его как обычную конфигурацию. Файл даёт доступ к конкретному подключению, занимает слот подписки и не предоставляет управление аккаунтом. Храните его как пароль. См. [FAQ Amnezia](https://docs.amnezia.org/ru/faq/).

Для встроенного управления подпиской Premium V2 требуется публичный ключ шлюза Amnezia в формате PEM, закодированный в Base64 (PROD_AGW_PUBLIC_KEY_B64). PROD_S3_ENDPOINT и FALLBACK_S3_ENDPOINT задают основные и резервные источники адресов прокси. PREM_V1_ENDPOINT применяется для распознавания старых конфигураций Premium V1. Это разные функции. Значения передаются при конфигурировании CMake. Клиентский ключ подписки не заменяет параметры сборки.

Запрос для [поддержки Amnezia](mailto:support@amnezia.org)

> Здравствуйте! Мы разрабатываем открытый неофициальный Android-форк AlzheimerVPN на базе AmneziaVPN 5.1.1.10 с идентификатором org.alzheimervpn.android. Хотим поддерживать действующие подписки через штатный libagw. Допускаете ли вы интеграцию для этого пакета? Как получать обновления публичного ключа шлюза, адреса источников прокси и настройки совместимости Premium V1? Есть ли тестовая среда, требования к подписи приложения, лимиты запросов и порядок обновления конфигурации? Что требуется для поддержки покупок и восстановления подписок через Google Play?

---

## Документация исходного проекта

# Amnezia VPN

### _The best client for self-hosted VPN_


[![Build Status](https://github.com/amnezia-vpn/amnezia-client/actions/workflows/deploy.yml/badge.svg?branch=dev)](https://github.com/amnezia-vpn/amnezia-client/actions/workflows/deploy.yml?query=branch:dev)
[![Gitpod ready-to-code](https://img.shields.io/badge/Gitpod-ready--to--code-blue?logo=gitpod)](https://gitpod.io/#https://github.com/amnezia-vpn/amnezia-client)

### [English]([https://github.com/amnezia-vpn/amnezia-client/blob/dev/README_RU.md](https://github.com/amnezia-vpn/amnezia-client/tree/dev?tab=readme-ov-file#)) | [Русский](https://github.com/amnezia-vpn/amnezia-client/blob/dev/README_RU.md)


[Amnezia](https://amnezia.org?utm_source=github&utm_campaign=amnezia_website-readme-en) is an open-source VPN client, with a key feature that enables you to deploy your own VPN server on your server.

[![Image](https://github.com/amnezia-vpn/amnezia-client/blob/dev/metadata/img-readme/uipic4.png)](https://amnezia.org)

### [Website](https://amnezia.org?utm_source=github&utm_campaign=amnezia_website-readme-en) | [Alt website link](https://storage.googleapis.com/amnezia/amnezia.org?utm_source=github&utm_campaign=amnezia_website-readme-en-mirror) | [Documentation](https://docs.amnezia.org) | [Troubleshooting](https://docs.amnezia.org/troubleshooting)

> [!TIP]
> If the [Amnezia website](https://amnezia.org?utm_source=github&utm_campaign=amnezia_website-readme-en) is blocked in your region, you can use an [Alternative website link](https://storage.googleapis.com/amnezia/amnezia.org?utm_source=github&utm_campaign=amnezia_website-readme-en-mirror).

<a href="https://amnezia.org/en/downloads?utm_source=github&utm_campaign=amnezia_button-readme-en"><img src="https://github.com/amnezia-vpn/amnezia-client/blob/dev/metadata/img-readme/download-website.svg" width="150" style="max-width: 100%; margin-right: 10px"></a>
<a href="https://storage.googleapis.com/amnezia/amnezia.org?m-path=/en/downloads&utm_source=github&utm_campaign=amnezia_button-readme-en-mirrow"><img src="https://github.com/amnezia-vpn/amnezia-client/blob/dev/metadata/img-readme/download-alt.svg" width="150" style="max-width: 100%;"></a>

[All releases](https://github.com/amnezia-vpn/amnezia-client/releases)

<br/>

<a href="https://www.testiny.io"><img src="https://github.com/amnezia-vpn/amnezia-client/blob/dev/metadata/img-readme/testiny.png" height="28px"></a>

## Features

- Very easy to use - enter your IP address, SSH login, password and Amnezia will automatically install VPN docker containers to your server and connect to the VPN.
- Classic VPN-protocols: OpenVPN, WireGuard and IKEv2 protocols.
- Protocols with traffic Masking (Obfuscation): OpenVPN over [Cloak](https://github.com/cbeuw/Cloak) plugin, Shadowsocks (OpenVPN over Shadowsocks), [AmneziaWG](https://docs.amnezia.org/documentation/amnezia-wg/) and XRay.
- Split tunneling support - add any sites to the client to enable VPN only for them or add Apps (only for Android and Desktop).
- Windows, MacOS, Linux, Android, iOS releases.
- Support for AmneziaWG protocol configuration on [Keenetic beta firmware](https://docs.keenetic.com/ua/air/kn-1611/en/6319-latest-development-release.html#UUID-186c4108-5afd-c10b-f38a-cdff6c17fab3_section-idm33192196168192-improved).

## Links

- [https://amnezia.org](https://amnezia.org/?utm_source=github&utm_campaign=amnezia_website-read) - Project website | [Alternative link (mirror)](https://storage.googleapis.com/amnezia/amnezia.org?utm_source=github&utm_campaign=amnezia_website-read)
- [https://docs.amnezia.org](https://docs.amnezia.org/?utm_source=github&utm_campaign=amnezia_website-read) - Documentation | [Alternative link (mirror)](https://storage.googleapis.com/amnezia/docs?utm_source=github&utm_campaign=amnezia_website-read)
- [https://www.reddit.com/r/AmneziaVPN](https://www.reddit.com/r/AmneziaVPN) - Reddit  
- [https://telegram.me/amnezia_vpn_en](https://telegram.me/amnezia_vpn_en) - Telegram support channel (English) 
- [https://telegram.me/amnezia_vpn_ir](https://telegram.me/amnezia_vpn_ir) - Telegram support channel (Farsi) 
- [https://telegram.me/amnezia_vpn_mm](https://telegram.me/amnezia_vpn_mm) - Telegram support channel (Myanmar)  
- [https://telegram.me/amnezia_vpn](https://telegram.me/amnezia_vpn) - Telegram support channel (Russian)
- [Get Premium for 6 or 12 months](https://storage.googleapis.com/amnezia/pay?utm_source=github&utm_campaign=ampay-read)

## Tech

AmneziaVPN uses several open-source projects to work:

- [OpenSSL](https://www.openssl.org/)
- [OpenVPN](https://openvpn.net/)
- [Qt](https://www.qt.io/)
- [LibSsh](https://libssh.org)
- [WireGuard](https://www.wireguard.com/)
- [Xray-core](https://xtls.github.io/en/)
- [Conan](https://conan.io/)
- and more...

## Help us with translations

Download the most actual translation files.

Go to ["Actions" tab](https://github.com/amnezia-vpn/amnezia-client/actions?query=is%3Asuccess+branch%3Adev), click on the first line.
Then scroll down to the "Artifacts" section and download "AmneziaVPN_translations".

Unzip this file.
Each *.ts file contains strings for one corresponding language.

Translate or correct some strings in one or multiple *.ts files and commit them back to this repository into the ``client/translations`` folder.
You can do it via a web-interface or any other method you're familiar with.

## Checking out the source code

Make sure to pull all submodules after checking out the repo.

```bash
git submodule update --init --recursive
```

## Hacking guide

Want to contribute? Welcome!

### Build requirements

* [`CMake`](https://cmake.org/download/)
* Compiler and underlying build system, depending on the target:
  - [Linux] Any of `make` and `gcc`
  - [Apple] [`Xcode`](https://developer.apple.com/xcode/) or [`Xcode command line tools`](https://developer.apple.com/xcode/)
  - [Windows] [`Visual Studio 2022`](https://aka.ms/vs/17/release/vs_community.exe) or [`VS 2022 Build Tools`](https://aka.ms/vs/17/release/vs_buildtools.exe)
  - [Android] [`Android SDK`](#installing-android-sdk) and [`Ninja`](https://ninja-build.org/)
* [`Qt 6.10+`](https://www.qt.io/download-open-source) with the following modules:
  - Core module for targeting platform (Desktop/Android/iOS)
  - Qt 5 Compatibility module
  - Qt Remote Objects
* [`Conan`](https://conan.io/downloads) package manager
  - On MacOS is enough just to use `homebrew` or install it in `.venv` in project root
  - Other systems must have it in `PATH`
* (Optional) Installer dependencies:
  - [Windows/Linux] [`Qt Installer Framework`](https://www.qt.io/download-open-source)
  - [Windows] [`WIX toolset`](https://github.com/wixtoolset/wix/releases)

### Building the project using scripts

* Run scripts located in `deploy` directory
* Basically, if dependencies are located in default installation paths, the scripts will find them automatically.
* If they differ, specify them using the following variables:
  - `QT_INSTALL_DIR` - Qt root installation folder
  - `QT_ROOT_PATH`   - Qt framework root directory
  - `QIF_ROOT_PATH`  - Qt Installer Framework root path
  - `ANDROID_HOME`   - Path to Android SDK root folder
  - and others. Check scripts for more

Unix-like:
```bash
# Build executables for the host platform
deploy/build.sh

# Or just
deploy/build.sh

# Build executables and installers for the host platform
deploy/build.sh --installer all

# Build Android APK and AAB
deploy/build.sh -t android --aab

# Call for help
deploy/build.sh -h
```

Windows:
```batch
:: Build executables for Windows
deploy/build.bat

:: Build executables with IFW installer for Windows
deploy/build.bat --installer ifw

:: Build executables with IFW and WIX installer for Windows
deploy/build.bat --installer ifw --installer wix

:: Or just
deploy/build.bat --installer all
```

### Developing the project in IDEs

* Basically, you can use any IDE that handles CMake and Qt kits properly to run configure and build steps, and to navigate through the code nicely. For example:
  - `Qt Creator`
  - `Visual Studio Code` with `Qt Extension Pack`
  - and so on

* To use `Xcode`, you have to configure project first by using `cmake`. The easiest way to do it is to use `Qt Creator` for configuration. Then open `AmneziaVPN.xcodeproj` file from the build folder by using `Xcode`. Note that none of the files changed are saved - the files actually getting changed in build directory. Copy them manually if necessary

* `Android studio` could be used in the same way - just configure the project by using `cmake` manually or by using `Qt Creator`. Open `<build-dir>/client/android-build` in `Android studio` then. Do not forget to copy the changes - everything you do is saved under the build directory actually.

### Installing Android SDK

* Android SDK could be installed using the following methods:
  - Using `Qt Creator`. Use `Preferences`->`SDKs`
  - Using `Android studio`. By default it installs necessary `SDKs` automatically during the installation
  - Manually by using `sdk-manager`. Check [this](https://developer.android.com/tools) page for details

## License

This project is licensed under the GNU General Public License v3.0 (see LICENSE) and also includes third-party components distributed under their own terms (see THIRD_PARTY_LICENSES.md).

## Donate

Patreon: [https://www.patreon.com/amneziavpn](https://www.patreon.com/amneziavpn)

Bitcoin: bc1qmhtgcf9637rl3kqyy22r2a8wa8laka4t9rx2mf <br>
USDT BEP20: 0x6abD576765a826f87D1D95183438f9408C901bE4 <br>
USDT TRC20: TELAitazF1MZGmiNjTcnxDjEiH5oe7LC9d <br>
XMR: 48spms39jt1L2L5vyw2RQW6CXD6odUd4jFu19GZcDyKKQV9U88wsJVjSbL4CfRys37jVMdoaWVPSvezCQPhHXUW5UKLqUp3 <br> 
TON: UQDpU1CyKRmg7L8mNScKk9FRc2SlESuI7N-Hby4nX-CcVmns
## Acknowledgments

This project is tested with BrowserStack.
We express our gratitude to [BrowserStack](https://www.browserstack.com) for supporting our project.
