# PRTG Domain Expiry Monitor

PowerShell-скрипт для PRTG Network Monitor, который отслеживает дату окончания регистрации доменных имён через WHOIS-запросы.

## Возможности

- Проверяет дату истечения домена через WHOIS
- Поддерживает домены с кириллицей (IDN/Punycode — `.рф`, `.su` и др.)
- Поддерживает форматы дат разных регистраторов (RU, COM, NET, ORG и др.)
- Возвращает валидный PRTG XML с количеством дней до истечения
- Настраиваемые пороги Warning / Error
- Таймаут на WHOIS-запрос (по умолчанию 30 сек)

## Требования

- PRTG Network Monitor
- PowerShell 5.1+
- [WhoisCL.exe](https://www.nirsoft.net/utils/whoiscl.html) от NirSoft (положить рядом со скриптом)

## Установка

1. Скопировать `domain_expires.ps1`, `WhoisCL.exe` и `whois-servers.txt` в папку на PRTG-зонде:
   ```
   C:\Program Files (x86)\PRTG Network Monitor\Custom Sensors\EXE
   ```

2. В PRTG создать сенсор:
   - Тип: **EXE/Script Advanced**
   - Скрипт: `domain_expires.ps1`
   - Параметры: `имя_домена` (например `esit24.ru` или `мой-сайт.рф`)

## Использование

```powershell
.\domain_expires.ps1 esit24.ru
.\domain_expires.ps1 мой-новороссийск.рф
.\domain_expires.ps1 xn----dtbsbdgikgdbazpac.xn--p1ai
```

### Пример вывода

```xml
<?xml version='1.0' encoding='UTF-8' ?>
<prtg>
  <result>
    <channel>DaysToExpire domain</channel>
    <unit>Days</unit>
    <LimitMinWarning>45</LimitMinWarning>
    <LimitMinError>30</LimitMinError>
    <LimitMode>1</LimitMode>
    <float>0</float>
    <value>272</value>
  </result>
  <text>Domain: esit24.ru</text>
</prtg>
```

## Пороги предупреждений

| Статус  | По умолчанию |
|---------|-------------|
| Warning | ≤ 45 дней   |
| Error   | ≤ 30 дней   |

Значения задаются в начале скрипта через переменные `$WARN_DAYS` и `$ERROR_DAYS`.

## Поддерживаемые WHOIS-поля

Скрипт распознаёт следующие поля из WHOIS-ответа:

- `Registry Expiry Date`
- `Registrar Registration Expiration Date`
- `Expiration Date`
- `expiry date`
- `paid-till` (RU/SU)
- `free-date` (RU/SU)

## Авторы

Copyright (c) 2026 [esit24.ru](https://esit24.ru), S.Elagin

## Лицензия

MIT
