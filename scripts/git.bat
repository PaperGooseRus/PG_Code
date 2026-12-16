@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul

cls

echo РАБОТА С GIT (АВТОКОММИТ)
echo.

where git >nul 2>nul
if errorlevel 1 (
    echo ОШИБКА: git не найден в PATH
    endlocal
    exit /b 1
)

rem Проверяем, что это git-репозиторий
git rev-parse --is-inside-work-tree >nul 2>nul
if errorlevel 1 (
    echo ОШИБКА: текущий каталог не является git-репозиторием
    endlocal
    exit /b 1
)

rem --- Чтение компонентов версии ---
set "MAJOR=0"
set "MINOR=0"
set "PATCH=0"
set "RC=0"

if exist "config\MAJOR.txt" (
    for /f "usebackq delims=" %%V in ("config\MAJOR.txt") do (
        if not defined MAJOR_READ set "MAJOR=%%V" & set "MAJOR_READ=1"
    )
)
if exist "config\MINOR.txt" (
    for /f "usebackq delims=" %%V in ("config\MINOR.txt") do (
        if not defined MINOR_READ set "MINOR=%%V" & set "MINOR_READ=1"
    )
)
if exist "config\PATCH.txt" (
    for /f "usebackq delims=" %%V in ("config\PATCH.txt") do (
        if not defined PATCH_READ set "PATCH=%%V" & set "PATCH_READ=1"
    )
)
if exist "config\RC.txt" (
    for /f "usebackq delims=" %%V in ("config\RC.txt") do (
        if not defined RC_READ set "RC=%%V" & set "RC_READ=1"
    )
)

rem Убираем возможные пробелы/переводы строк
set "MAJOR=!MAJOR: =!"
set "MINOR=!MINOR: =!"
set "PATCH=!PATCH: =!"
set "RC=!RC: =!"

set "OLD_VERSION=!MAJOR!.!MINOR!.!PATCH!-RC!RC!"

rem --- Инкремент RC ---
set /a RC=!RC!+1
set "NEW_VERSION=!MAJOR!.!MINOR!.!PATCH!-RC!RC!"

echo Старая версия: !OLD_VERSION!
echo Новая версия:  !NEW_VERSION!
echo.

rem Записываем новый RC в файл
> "config\RC.txt" echo !RC!
if errorlevel 1 (
    echo ОШИБКА: не удалось записать config\RC.txt
    endlocal
    exit /b 1
)

rem --- Анализ изменений в git ---
set "CHANGED_CODE=0"
set "CHANGED_CONFIG=0"

for /f "delims=" %%F in ('git status --porcelain') do (
    set "LINE=%%F"
    set "FILE=!LINE:~3!"
    set "FILE=!FILE:\=/!"

    echo !FILE! | findstr /i /b "config/" >nul
    if not errorlevel 1 (
        set /a CHANGED_CONFIG+=1
    ) else (
        set /a CHANGED_CODE+=1
    )
)

echo Изменённых файлов в config: !CHANGED_CONFIG!
echo Изменённых файлов вне config: !CHANGED_CODE!
echo.

rem Если изменений вне config нет - коммит не делаем
if !CHANGED_CODE! equ 0 (
    echo Изменений в коде нет - коммит не требуется
    echo RC увеличен до !RC! и сохранён в config\RC.txt
    endlocal
    exit /b 0
)

echo Обнаружены изменения в коде - выполняем автокоммит
echo.

git add -A
if errorlevel 1 (
    echo ОШИБКА: git add
    endlocal
    exit /b 1
)

set "COMMIT_MSG=Auto-commit: build successful (version !NEW_VERSION!)"

git commit -m "!COMMIT_MSG!"
if errorlevel 1 (
    echo ОШИБКА: git commit
    endlocal
    exit /b 1
)

echo.
echo Автокоммит выполнен: !COMMIT_MSG!
endlocal