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

rem Собираем список изменённых файлов (tracked + untracked)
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

rem Если изменений нет вообще - выходим успешно
if !CHANGED_CONFIG! equ 0 if !CHANGED_CODE! equ 0 (
    echo Нет изменений для коммита
    endlocal
    exit /b 0
)

rem Если изменились ТОЛЬКО файлы в config - не коммитим
if !CHANGED_CODE! equ 0 (
    echo Изменились только файлы в config - коммит не требуется
    endlocal
    exit /b 0
)

echo Обнаружены изменения в коде - выполняем автокоммит
echo.

rem Читаем текущую версию из config\version.txt (если есть)
set "VERSION=unknown"
set "VERSION_READ="
if exist "config\version.txt" (
    for /f "usebackq delims=" %%V in ("config\version.txt") do (
        if not defined VERSION_READ (
            set "VERSION=%%V"
            set "VERSION_READ=1"
        )
    )
)

rem Добавляем все изменения
git add -A
if errorlevel 1 (
    echo ОШИБКА: git add
    endlocal
    exit /b 1
)

rem Формируем сообщение коммита
set "COMMIT_MSG=Auto-commit: build successful (version !VERSION!)"

git commit -m "!COMMIT_MSG!"
if errorlevel 1 (
    echo ОШИБКА: git commit
    endlocal
    exit /b 1
)

echo.
echo Автокоммит выполнен: !COMMIT_MSG!
endlocal