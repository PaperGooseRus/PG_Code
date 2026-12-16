# Использование `setlocal` в Windows CMD

**`setlocal`** начинает локализацию переменных среды в пакетном файле. Все изменения переменных после этой команды действуют только до встречи с `endlocal` или до конца файла, после чего восстанавливаются прежние значения .

## Синтаксис

```cmd
setlocal [enableextensions | disableextensions] [enabledelayedexpansion | disabledelayedexpansion]
```

## Основные примеры

```cmd
@echo off
setlocal
set PATH=g:\programs\superapp;%PATH%
call superapp > c:\superapp.out
endlocal
start notepad c:\superapp.out
```

Здесь изменение `PATH` не «протекает» за пределы скрипта .

**Включение отложенного раскрытия переменных** (частая причина использования `setlocal`):

```cmd
setlocal enabledelayedexpansion
set var=before
if "x"=="x" (
    set var=after
    echo !var!   :: выведет "after" благодаря enabledelayedexpansion
)
```

Без `enabledelayedexpansion` внутри блока `( )` вывелось бы старое значение `before`.

## Ключевые особенности

- **Область действия**: изменения среды локальны для текущего пакетного файла. `Cmd.exe` восстанавливает предыдущие настройки при `endlocal` или по достижении конца файла .
- **Вне скрипта не работает**: если запустить `setlocal` прямо в командной строке, эффекта не будет .
- **Вложенность**: можно использовать несколько `setlocal`/`endlocal` в одном скрипте .
- **`ERRORLEVEL`**: с аргументами (`enableextensions` и т.п.) устанавливается в `0`, без аргументов — в `1`. Это можно использовать для проверки доступности расширений .

## Типичный шаблон для скриптов

```cmd
@echo off
setlocal enabledelayedexpansion
:: ... основной код ...
endlocal
```

Связка `setlocal enabledelayedexpansion` — стандартная практика для скриптов, где переменные изменяются внутри циклов `for` или блоков `if`.