<div align="center">
<img src="AlzheimerVPN-round.png" width="160" alt="AlzheimerVPN">
  <h1>AlzheimerVPN</h1>
<p><b>Знакомый VPN-клиент. Свой взгляд на детали.</b></p>
<p>Независимый форк AmneziaVPN для Windows и Android<br>с акцентом на удобство и оформление интерфейса.</p>
<p>
<a href="https://github.com/morgme/AlzheimerVPN/releases/tag/v1.0.4"><img src="https://img.shields.io/badge/Windows-1.0.4%20%7C%20x64-3979c9?style=for-the-badge" alt="Windows 1.0.4 x64"></a>
<a href="https://github.com/morgme/AlzheimerVPN/releases/tag/android-2218"><img src="https://img.shields.io/badge/Android-2218%20%7C%20Beta-7864c9?style=for-the-badge" alt="Android 2218 Beta"></a>
<a href="https://t.me/AlzheimerVPN"><img src="https://img.shields.io/badge/Telegram-канал-229ED9?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram"></a>
</p>
<p><a href="https://github.com/morgme/AlzheimerVPN/releases/tag/v1.0.4"><b>Windows</b></a> · <a href="https://github.com/morgme/AlzheimerVPN/releases/tag/android-2218"><b>Android Beta</b></a> · <a href="https://github.com/morgme/AlzheimerVPN/releases"><b>Все релизы</b></a></p>
</div>

---

## Что внутри

- **Windows:** компактное окно, обновлённые кнопка подключения и навигация, локальное редактирование названия, города и флага сервера.
- **Статистика и задержка:** учёт времени подключения; проверка задержки в Windows выключена по умолчанию.
- **Android Beta:** новая анимация подключения, плавные переходы, контрастные карточки и обновлённая навигация.

## Загрузки

| Платформа | Выпуск | Где скачать |
| :--- | :--- | :--- |
| Windows x64 | 1.0.4 | [Скачать MSI](https://github.com/morgme/AlzheimerVPN/releases/download/v1.0.4/AlzheimerVPN-1.0.4-windows-x64.msi) |
| Android 11+ · ARM64 | 2218 Beta | [Скачать APK](https://github.com/morgme/AlzheimerVPN/releases/download/android-2218/AlzheimerVPN-2218-release-arm64.apk) |

## Установка и обновление

**Windows.** Отключите VPN и выйдите из клиента через трей, затем откройте MSI с правами администратора. При первом запуске добавьте подписку Premium или импортируйте профиль: данные из оригинального клиента автоматически не переносятся.

**Android.** Установите подписанный APK поверх предыдущего Release. Бета-версия рассчитана на Android 11+ и ARM64.

Подробные инструкции и ограничения находятся на страницах релизов выше.

## Проверка файлов

Windows MSI не имеет подписи Authenticode. Сверьте SHA-256 с `SHA256SUMS.txt`: совпадение подтверждает целостность файла, но не издателя.

Для Android и Windows контрольные суммы доступны в [checksums](checksums).

## Исходный код

[Android 2218 Beta](android) · [Windows 1.0.4](windows)

В обеих версиях добавлены минутный кэш сведений о подписке, защита от повторных нажатий и пауза при ответе 429. [Сравнение запросов с AmneziaVPN](android/tests/api_traffic/README.md). В Android из журнала Activity убраны пути к файлам и подробности ошибок конфигурации.

Elixir, OCaml и SPARK (Ada) используются для генерации и проверки правил. Клиенты выполняют их на Kotlin и C++.

## Связь

Обновления — в [Telegram-канале](https://t.me/AlzheimerVPN). Авторы: @morgme и @pwsanhez_xd.

При сообщении об ошибке укажите версию приложения и устройства. Не присылайте пароли, ключи подписки и конфиги.
