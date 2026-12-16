@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "ERRORLEVEL="
chcp 65001 >nul
cd /d "%~dp0.." || exit /b 1
echo === ВЕРСИОНИРОВАНИЕ И GIT ===
set "AUTO=0"
set "NO_COMMIT=0"
:args
if "%~1"=="" goto preflight
if /i "%~1"=="-Auto" (set "AUTO=1" & shift & goto args)
if /i "%~1"=="-NoCommit" (set "NO_COMMIT=1" & shift & goto args)
echo [FAIL] Неизвестный параметр: "%~1"
exit /b 2

:preflight
where git.exe || exit /b 1
git.exe --version || exit /b 1
git.exe rev-parse --is-inside-work-tree || exit /b 1
if defined GIT_INDEX_FILE (echo [FAIL] Используется внешний GIT_INDEX_FILE. & exit /b 1)
if not exist "config\" (echo [FAIL] Нет config. & exit /b 1)
if not exist "logs\" (
    mkdir "logs" || exit /b 1
)
if not "%AUTO%"=="1" (
    echo Запускайте этот модуль только после успешной сборки.
    choice /C YN /M "Обновить RC и выполнить настроенное действие Git"
    if errorlevel 2 exit /b 0
    if not errorlevel 1 exit /b 1
)
rem Не допускать двух параллельных операций версионирования.
mkdir "logs\git.lock" 2>nul
if errorlevel 1 (
    echo [FAIL] Версионирование уже запущено или осталась блокировка logs\git.lock.
    exit /b 1
)
set "WORK=%CD%\logs\git_%RANDOM%_%RANDOM%"
mkdir "%WORK%" || goto fail_before
set "INDEX_DIRTY=0"
set "SRC_EXISTED=0"
set "DST_EXISTED=0"
set "INDEX_EXISTED=0"
set "SYNC=0"
git.exe rev-parse --show-prefix >"%WORK%\prefix.txt" || goto fail_before
set "PREFIX="
for /f "usebackq delims=" %%P in ("%WORK%\prefix.txt") do set "PREFIX=%%P"
if defined PREFIX (
    echo [FAIL] Корень проекта не совпадает с корнем репозитория.
    goto fail_before
)
git.exe rev-parse --path-format=absolute --git-path index >"%WORK%\index-path.txt" || goto fail_before
set "INDEX="
for /f "usebackq delims=" %%P in ("%WORK%\index-path.txt") do set "INDEX=%%P"
if not defined INDEX (
    echo [FAIL] Git не вернул путь к индексу.
    goto fail_before
)
echo Путь Git к индексу: "%INDEX%"
rem Git for Windows возвращает D:/...; COPY и FC используют нативный путь.
set "INDEX=%INDEX:/=\%"
echo Путь Windows к индексу: "%INDEX%"
if exist "%INDEX%\" (
    echo [FAIL] Путь к индексу указывает на каталог, а не файл.
    goto fail_before
)
if exist "%INDEX%.lock" (
    echo [FAIL] Git index заблокирован другой командой.
    goto fail_before
)
for %%M in (MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply sequencer) do (
    call :check_operation %%M
    if errorlevel 1 goto fail_before
)
git.exe diff --name-only --diff-filter=U >"%WORK%\conflicts.txt" || goto fail_before
for %%F in ("%WORK%\conflicts.txt") do if not "%%~zF"=="0" (
    echo [FAIL] Есть неразрешённые конфликты.
    goto fail_before
)
if "%NO_COMMIT%"=="0" (
    git.exe symbolic-ref --quiet HEAD >nul
    if errorlevel 1 (echo [FAIL] Detached HEAD. Автокоммит запрещён. & goto fail_before)
)
rem Никогда не включать уже staged служебные файлы в автоматический коммит.
git.exe diff --cached --quiet -- build/ logs/ .cache/ .vs/
if errorlevel 1 (
    echo [FAIL] В индексе есть служебные файлы или ошибка Git. Проверьте git status.
    goto fail_before
)
echo --- Компоненты версии ---
for %%K in (MAJOR MINOR PATCH RC) do (
    call :component %%K
    if errorlevel 1 goto fail_before
)
if %RC% GEQ 999999999 (
    echo [FAIL] Счётчик RC достиг предела 999999999.
    goto fail_before
)
set "OLD_VERSION=%MAJOR%.%MINOR%.%PATCH%-RC%RC%"
set /a "NEXT_RC=RC+1"
set "NEW_VERSION=%MAJOR%.%MINOR%.%PATCH%-RC%NEXT_RC%"
echo Старая версия: %OLD_VERSION%
echo Новая версия:  %NEW_VERSION%
if exist "build.ps1" echo [WARN] Найден старый build.ps1. Он не используется; проверьте, не попадёт ли он в автокоммит.

rem Проверяем статус до изменения RC; не разбираем имена файлов по пробелам.
git.exe status --porcelain=v1 --untracked-files=all --no-renames -- config/ >"%WORK%\config-status.txt" || goto fail_before
git.exe status --porcelain=v1 --untracked-files=all --no-renames -- . ":(exclude)config/**" ":(exclude)build/**" ":(exclude)logs/**" ":(exclude).cache/**" ":(exclude).vs/**" >"%WORK%\code-status.txt" || goto fail_before
set /a "CHANGED_CONFIG=0,CHANGED_CODE=0"
for /f "usebackq delims=" %%L in ("%WORK%\config-status.txt") do set /a "CHANGED_CONFIG+=1"
for /f "usebackq delims=" %%L in ("%WORK%\code-status.txt") do set /a "CHANGED_CODE+=1"
echo.
echo Изменений в config до обновления RC: %CHANGED_CONFIG%
type "%WORK%\config-status.txt"
echo Изменений вне config и служебных каталогов: %CHANGED_CODE%
type "%WORK%\code-status.txt"
echo.
rem Резервные копии нужны для отката RC и индекса при ошибках.
echo --- Подготовка транзакции ---
echo Каталог резервных копий: "%WORK%"
echo [1/4] Резервная копия исходного RC
if exist "config\RC.txt" (
    call :copy_verified "config\RC.txt" "%WORK%\source.rc" || goto fail_before
    set "SRC_EXISTED=1"
) else (
    echo [INFO] Исходный RC отсутствует; будет создан после подготовки.
)
echo [2/4] Резервная копия RC собранного приложения
if exist "build\bin\config\" (
    set "SYNC=1"
    if exist "build\bin\config\RC.txt" (
        call :copy_verified "build\bin\config\RC.txt" "%WORK%\binary.rc" || goto fail_before
        set "DST_EXISTED=1"
    ) else (
        echo [INFO] RC приложения отсутствует; будет создан.
    )
) else (
    echo [INFO] Каталога build\bin\config нет; изменится только исходный RC.
)
echo [3/4] Резервная копия индекса Git
if exist "%INDEX%" (
    call :copy_verified "%INDEX%" "%WORK%\index.backup" || goto fail_before
    set "INDEX_EXISTED=1"
) else (
    echo [INFO] Индекс Git отсутствует; допустимо для нового репозитория.
)
echo [4/4] Подготовка нового RC: %NEXT_RC%
>"%WORK%\new.rc" echo %NEXT_RC%
if not exist "%WORK%\new.rc" (
    echo [FAIL] Не удалось создать "%WORK%\new.rc".
    goto fail_before
)
findstr /l /x /c:"%NEXT_RC%" "%WORK%\new.rc" >nul
if errorlevel 1 (
    echo [FAIL] Записанное значение RC не соответствует ожидаемому.
    goto fail_before
)
echo [PASS] Подготовка завершена. Рабочие файлы до этого момента не изменялись.
echo --- Запись RC ---
call :copy_verified "%WORK%\new.rc" "config\RC.txt" || goto rollback
if "%SYNC%"=="1" (
    call :copy_verified "config\RC.txt" "build\bin\config\RC.txt" || goto rollback
    echo RC синхронизирован с build\bin\config\RC.txt.
) else (
    echo [INFO] Каталога build\bin\config нет; изменён только исходный RC.
)
echo RC увеличен: %RC% -^> %NEXT_RC%
if "%NO_COMMIT%"=="1" (
    echo [SKIP] Коммит отключён параметром -NoCommit.
    goto success
)
if %CHANGED_CODE% EQU 0 (
    echo Изменений вне config нет. Коммит не требуется.
    goto success
)
echo Автокоммит версии %NEW_VERSION%.
echo Внимание: сохраняются все изменения проекта вне служебных каталогов.
set "INDEX_DIRTY=1"
git.exe add -A -- . ":(exclude)build/**" ":(exclude)logs/**" ":(exclude).cache/**" ":(exclude).vs/**" || goto rollback
git.exe ls-files --error-unmatch "config/RC.txt" >nul || goto rollback
git.exe diff --cached --stat || goto rollback
git.exe commit -m "Auto-commit: build successful (version %NEW_VERSION%)" || goto rollback
echo [PASS] Коммит создан. Push не выполняется.
git.exe log -1 --oneline
goto success

:rollback
echo [FAIL] Операция не завершена. Восстанавливаем исходное состояние.
set "ROLLBACK_FAILED=0"
if "%SRC_EXISTED%"=="1" (
    call :copy_verified "%WORK%\source.rc" "config\RC.txt" || set "ROLLBACK_FAILED=1"
) else (
    if exist "config\RC.txt" del /q "config\RC.txt"
    if exist "config\RC.txt" set "ROLLBACK_FAILED=1"
)
if "%SYNC%"=="1" (
    if "%DST_EXISTED%"=="1" (
        call :copy_verified "%WORK%\binary.rc" "build\bin\config\RC.txt" || set "ROLLBACK_FAILED=1"
    ) else (
        if exist "build\bin\config\RC.txt" del /q "build\bin\config\RC.txt"
        if exist "build\bin\config\RC.txt" set "ROLLBACK_FAILED=1"
    )
)
if "%INDEX_DIRTY%"=="1" (
    if "%INDEX_EXISTED%"=="1" (
        call :copy_verified "%WORK%\index.backup" "%INDEX%" || set "ROLLBACK_FAILED=1"
    ) else (
        if exist "%INDEX%" del /q "%INDEX%"
        if exist "%INDEX%" set "ROLLBACK_FAILED=1"
    )
)
if "%ROLLBACK_FAILED%"=="1" (
    echo [FAIL] Откат не завершён; резервные копии: "%WORK%"
) else (
    echo RC и индекс восстановлены. Другие файлы пользователя не удалялись.
)
goto fail_before

:success
if exist "%WORK%\index.backup" del /q "%WORK%\index.backup"
echo Итоговая версия: %NEW_VERSION%
if defined LOG_DIR if exist "%LOG_DIR%\" >"%LOG_DIR%\version.txt" echo %NEW_VERSION%
rmdir "logs\git.lock" || echo [WARN] Не удалось удалить пустую блокировку git.lock.
exit /b 0
:fail_before
echo Подробности и резервные копии: "%WORK%"
rmdir "logs\git.lock" 2>nul
exit /b 1

:copy_verified
rem Аргументы передаются в кавычках; оба пути уже в формате Windows.
echo [COPY] "%~1" -^> "%~2"
if not exist "%~1" (
    echo [FAIL] Исходный файл не найден: "%~1"
    exit /b 1
)
if exist "%~1\" (
    echo [FAIL] Источник является каталогом: "%~1"
    exit /b 1
)
copy /y /b "%~1" "%~2"
set "COPY_RC=%errorlevel%"
if not "%COPY_RC%"=="0" (
    echo [FAIL] COPY завершился с кодом %COPY_RC%.
    exit /b 1
)
if not exist "%~2" (
    echo [FAIL] COPY не создал файл: "%~2"
    exit /b 1
)
fc.exe /b "%~1" "%~2" >nul
set "VERIFY_RC=%errorlevel%"
if not "%VERIFY_RC%"=="0" (
    echo [FAIL] FC /B: копия не подтверждена, код %VERIFY_RC%.
    fc.exe /b "%~1" "%~2"
    exit /b 1
)
echo [PASS] Копия проверена побайтно.
exit /b 0

:check_operation
set "OP_PATH="
git.exe rev-parse --path-format=absolute --git-path %~1 >"%WORK%\op-path.txt" || exit /b 1
for /f "usebackq delims=" %%P in ("%WORK%\op-path.txt") do set "OP_PATH=%%P"
if not defined OP_PATH exit /b 1
set "OP_PATH=%OP_PATH:/=\%"
if exist "%OP_PATH%" (
    echo [FAIL] Git-операция уже выполняется: %~1
    exit /b 1
)
exit /b 0

:component
set "VALUE=0"
set "VERSION_FILE=config\%~1.txt"
if not exist "%VERSION_FILE%" goto component_done
for %%F in ("%VERSION_FILE%") do if "%%~zF"=="0" goto component_done
rem Только одна непустая строка из цифр; никаких выражений set /a из файла.
findstr /r /v /x /c:"[ 	]*[0-9][0-9]*[ 	]*" /c:"[ 	]*" "%VERSION_FILE%" >nul
if errorlevel 2 goto bad_component
if not errorlevel 1 goto bad_component
set "LINES=0"
for /f "usebackq tokens=1" %%V in ("%VERSION_FILE%") do (
    set /a "LINES+=1"
    set "VALUE=%%V"
)
if "%LINES%"=="0" goto component_done
if not "%LINES%"=="1" goto bad_component
echo(%VALUE%| findstr /r /x "[0-9][0-9]*" >nul
if errorlevel 1 goto bad_component
:strip_zero
if "%VALUE%"=="0" goto component_done
if "%VALUE:~0,1%"=="0" (
    set "VALUE=%VALUE:~1%"
    goto strip_zero
)
if not "%VALUE:~9%"=="" goto bad_component
:component_done
set "%~1=%VALUE%"
echo %~1 = %VALUE%
exit /b 0
:bad_component
echo [FAIL] Некорректный компонент версии: "%VERSION_FILE%"
exit /b 1
