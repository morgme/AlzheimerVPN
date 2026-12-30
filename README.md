<div align="center">
<img src="AlzheimerVPN-round.png" width="160" alt="AlzheimerVPN">
  <h1>AlzheimerVPN</h1>
<p><b>Знакомый VPN-клиент. Свой взгляд на детали.</b></p>
<p>Независимый форк AmneziaVPN для Windows и Android<br>с акцентом на удобство и оформление интерфейса.</p>
<p>
<a href="https://github.com/morgme/AlzheimerVPN/releases/tag/v1.0.2"><img src="https://img.shields.io/badge/Windows-1.0.2%20%7C%20x64-3979c9?style=for-the-badge" alt="Windows 1.0.2 x64"></a>
<a href="https://github.com/morgme/AlzheimerVPN/releases/tag/android-2212"><img src="https://img.shields.io/badge/Android-2212%20%7C%20Beta-7864c9?style=for-the-badge" alt="Android 2212 Beta"></a>
<a href="https://t.me/AlzheimerVPN"><img src="https://img.shields.io/badge/Telegram-канал-229ED9?style=for-the-badge&logo=telegram&logoColor=white" alt="Telegram"></a>
</p>
<p><a href="https://github.com/morgme/AlzheimerVPN/releases/tag/v1.0.2"><b>Windows</b></a> · <a href="https://github.com/morgme/AlzheimerVPN/releases/tag/android-2212"><b>Android Beta</b></a> · <a href="https://github.com/morgme/AlzheimerVPN/releases"><b>Все релизы</b></a></p>
</div>

---

## Что внутри

- **Windows:** компактное окно, обновлённые кнопка подключения и навигация, локальное редактирование названия, города и флага сервера.
- **Статистика и задержка:** учёт времени подключения; проверка задержки в Windows выключена по умолчанию.
- **Android Beta:** новая анимация подключения, плавные переходы, контрастные карточки и обновлённая навигация.

## Загрузки

| Платформа | Выпуск | Где скачать |
| :--- | :--- | :--- |
| Windows x64 | 1.0.2 | [MSI, суммы и исходники](https://github.com/morgme/AlzheimerVPN/releases/tag/v1.0.2) |
| Android 11+ · ARM64 | 2212 Beta | [Release APK](https://github.com/morgme/AlzheimerVPN/releases/tag/android-2212) |

## Установка и обновление

**Windows.** Отключите VPN и выйдите из клиента через трей, затем откройте MSI с правами администратора. При первом запуске добавьте подписку Premium или импортируйте профиль: данные из оригинального клиента автоматически не переносятся.

**Android.** Для обновления Release используйте Release: Это бета-версия для Android 11+ на ARM64.

Подробные инструкции и ограничения находятся на страницах релизов выше.

## Проверка файлов

Windows MSI не имеет подписи Authenticode. Сверьте SHA-256 с `SHA256SUMS.txt`: совпадение подтверждает целостность файла, но не издателя.

В Android-релизе `SHA256SUMS.txt` содержит суммы Release и Telegram.txt.

## Исходный код

[Android 2216 Beta](android) · [Windows 1.0.3](windows)

В обеих версиях обновлены расчёт задержки, статистика сессий и импорт флагов. В Android из журнала Activity убраны пути к файлам и подробности ошибок конфигурации.

Elixir, OCaml и SPARK (Ada) используются для генерации и проверки правил. Клиенты выполняют их на Kotlin и C++.

## Связь

Обновления — в [Telegram-канале](https://t.me/AlzheimerVPN). Авторы: @morgme и @pwsanhez_xd.

При сообщении об ошибке укажите версию приложения и устройства. Не присылайте пароли, ключи подписки и конфиги.
