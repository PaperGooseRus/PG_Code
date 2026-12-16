@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
cls
cd /d "%~dp0" || exit /b 1

set "QUIET=0"
set "NO_PAUSE=0"
set "CLEAR=0"
set "OPEN_DOCS=0"
set "SKIP_FORMAT=0"
set "SKIP_TIDY=0"
set "SKIP_DOCS=0"
set "NO_RUN=0"
set "SKIP_DRM=1"
set "SKIP_GDB=1"
set "SKIP_GIT=0"
set "NO_COMMIT=0"
:args
if "%~1"=="" goto ready
if /i "%~1"=="-Help" goto help
if /i "%~1"=="/?" goto help
if /i "%~1"=="-Quiet" (set "QUIET=1" & shift & goto args)
if /i "%~1"=="-NoPause" (set "NO_PAUSE=1" & shift & goto args)
if /i "%~1"=="-Clear" (set "CLEAR=1" & shift & goto args)
if /i "%~1"=="-OpenDocs" (set "OPEN_DOCS=1" & shift & goto args)
if /i "%~1"=="-SkipFormat" (set "SKIP_FORMAT=1" & shift & goto args)
if /i "%~1"=="-SkipTidy" (set "SKIP_TIDY=1" & shift & goto args)
if /i "%~1"=="-SkipDocs" (set "SKIP_DOCS=1" & shift & goto args)
if /i "%~1"=="-NoRun" (set "NO_RUN=1" & shift & goto args)
if /i "%~1"=="-DrMemory" (set "SKIP_DRM=0" & shift & goto args)
if /i "%~1"=="-Gdb" (set "SKIP_GDB=0" & shift & goto args)
if /i "%~1"=="-NoGit" (set "SKIP_GIT=1" & shift & goto args)
if /i "%~1"=="-NoCommit" (set "NO_COMMIT=1" & shift & goto args)
echo [ОШИБКА] Неизвестный параметр: "%~1"
exit /b 2
:help
echo build.bat [-Quiet] [-NoPause] [-Clear] [-OpenDocs]
echo           [-SkipFormat] [-SkipTidy] [-SkipDocs] [-NoRun]
echo           [-DrMemory] [-Gdb] [-NoGit] [-NoCommit]
echo.
echo По умолчанию: чистая сборка, паузы, предложение открыть документацию,
echo обновление RC и автокоммит при изменениях вне config.
echo -NoPause: без пауз и вопросов; -OpenDocs: открыть HTML.
echo -Quiet: вывод только этапов и результатов; полные журналы остаются.
echo -Clear: очищать экран перед следующим этапом.
echo -DrMemory / -Gdb: включить дополнительные проверки.
echo -NoGit: не обновлять RC и не коммитить.
echo -NoCommit: обновить RC, но не коммитить.
echo Пропуск обязательной проверки автоматически запрещает RC и коммит.
exit /b 0

:ready
set "ERRORLEVEL="
if "%SKIP_FORMAT%"=="1" set "SKIP_GIT=1"
if "%SKIP_TIDY%"=="1" set "SKIP_GIT=1"
if "%SKIP_DOCS%"=="1" set "SKIP_GIT=1"
if "%NO_RUN%"=="1" set "SKIP_GIT=1"
if not exist "logs\" (
    mkdir "logs" || exit /b 1
)
mkdir "logs\build.lock" 2>nul
if errorlevel 1 (
    echo [FAIL] Другая сборка запущена или осталась блокировка logs\build.lock.
    exit /b 1
)
:unique
set "LOG_DIR=%CD%\logs\run_%RANDOM%_%RANDOM%"
if exist "%LOG_DIR%" goto unique
mkdir "%LOG_DIR%" || goto init_fail
set "SUMMARY=%LOG_DIR%\summary.txt"
>"%SUMMARY%" echo PaperGoose_Code - %date% %time%
if errorlevel 1 goto init_fail
>>"%SUMMARY%" echo Корень: "%CD%"
>>"%SUMMARY%" echo.
echo ============================================================
echo PaperGoose_Code - полный конвейер BAT/CMD
echo Журналы: "%LOG_DIR%"
echo ============================================================

call :stage 01 "Проверка среды" "Пути, версии и доступность нужных инструментов" "where + --version" 0
if errorlevel 1 goto failed
call :stage 02 "Очистка build" "Удаление старых результатов, журналов это не касается" "dir /s + rmdir /s /q build" 0
if errorlevel 1 goto failed
call :stage 03 "Подготовка build" "Создание чистого каталога" "mkdir build" 0
if errorlevel 1 goto failed
call :stage 04 "Форматирование" "Файлы, SHA-256, изменения и ошибки" "scripts\clangformat.bat" %SKIP_FORMAT%
if errorlevel 1 goto failed
call :stage 05 "Конфигурация CMake" "Параметры, исходники, Ninja и база команд" "cmake -S . -B build -G Ninja -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DBUILD_TESTING=ON" 0
if errorlevel 1 goto failed
call :stage 06 "Компиляция и линковка" "Полные команды и диагностика компилятора" "cmake --build build --verbose" 0
if errorlevel 1 goto failed
call :stage 07 "Статический анализ" "Диагностика каждой единицы трансляции" "scripts\clangtidy.bat" %SKIP_TIDY%
if errorlevel 1 goto failed
call :stage 08 "Документация" "Генерация HTML и проверка результата" "scripts\doxygen.bat" %SKIP_DOCS%
if errorlevel 1 goto failed
if "%SKIP_DOCS%"=="0" call :docs_prompt
call :stage 09 "Dr. Memory" "Проверка ошибок памяти и отчёта" "scripts\drmemory.bat" %SKIP_DRM%
if errorlevel 1 goto failed
call :stage 10 "GDB" "Запуск под отладчиком и проверка кода завершения" "scripts\gdb.bat" %SKIP_GDB%
if errorlevel 1 goto failed
call :stage 11 "CTest" "Автоматические тесты с полным выводом" "ctest --test-dir build -V --output-on-failure --no-tests=error" 0
if errorlevel 1 goto failed
call :stage 12 "Пробный запуск" "Запуск точного EXE и проверка кода возврата" "build\bin\PaperGoose_Code.exe" %NO_RUN%
if errorlevel 1 goto failed
call :stage 13 "Версия и Git" "Увеличение RC, синхронизация config, автокоммит" "scripts\git.bat -Auto" %SKIP_GIT%
if errorlevel 1 goto failed
set "FINAL_CODE=0"
goto finish

:failed
set "FINAL_CODE=%STAGE_RC%"
if "%FINAL_CODE%"=="0" set "FINAL_CODE=1"
set /a "NEXT=1%ID%-100+1"
for /l %%N in (%NEXT%,1,13) do >>"%SUMMARY%" echo [NOT RUN] Этап %%N - остановка конвейера
:finish
>>"%SUMMARY%" echo.
>>"%SUMMARY%" echo Завершение: %date% %time%
>>"%SUMMARY%" echo Код конвейера: %FINAL_CODE%
if exist "%LOG_DIR%\version.txt" (
    >>"%SUMMARY%" echo Итоговая версия:
    type "%LOG_DIR%\version.txt" >>"%SUMMARY%"
)
if exist "config\RC.txt" (
    >>"%SUMMARY%" echo Текущий RC:
    type "config\RC.txt" >>"%SUMMARY%"
    >>"%SUMMARY%" echo.
)
echo.
echo ==================== ИТОГОВЫЙ ОТЧЁТ ======================
type "%SUMMARY%"
echo ------------------------------------------------------------
if exist "config\RC.txt" (
    echo Текущий RC:
    type "config\RC.txt"
    echo.
)
echo Журналы: "%LOG_DIR%"
if not "%FINAL_CODE%"=="0" echo [FAIL] Выполнение остановлено. См. журнал проблемного этапа.
if "%FINAL_CODE%"=="0" if "%SKIP_GIT%"=="1" echo [PASS] Включённые этапы пройдены; RC и Git пропущены.
if "%FINAL_CODE%"=="0" if "%SKIP_GIT%"=="0" echo [PASS] Включённые этапы пройдены; этап RC/Git завершён.
rmdir "logs\build.lock" 2>nul
exit /b %FINAL_CODE%

:init_fail
echo [FAIL] Не удалось создать журнал сборки.
rmdir "logs\build.lock" 2>nul
exit /b 1

:stage
set "ID=%~1"
set "STAGE_NAME=%~2"
set "STAGE_WHY=%~3"
set "STAGE_CMD=%~4"
set "STAGE_LOG=%LOG_DIR%\%ID%.log"
set "STAGE_RC=0"
if "%CLEAR%"=="1" cls
echo.
echo ============================================================
echo [%ID%/13] %STAGE_NAME%
echo Зачем: %STAGE_WHY%
echo Команда: %STAGE_CMD%
echo Журнал: "%STAGE_LOG%"
echo ============================================================
if "%~5"=="1" goto stage_skip
>"%STAGE_LOG%" echo [%ID%] %STAGE_NAME%
if errorlevel 1 (set "STAGE_RC=1" & exit /b 1)
>>"%STAGE_LOG%" echo Зачем: %STAGE_WHY%
>>"%STAGE_LOG%" echo Команда: %STAGE_CMD%
>>"%STAGE_LOG%" echo Начало: %date% %time%
>>"%STAGE_LOG%" echo -------------------- ВЫВОД --------------------
call :clock START_SECONDS
echo Выполняется... Полный вывод будет показан после завершения этапа.
call :task_%ID% >>"%STAGE_LOG%" 2>&1
set "STAGE_RC=%errorlevel%"
call :clock END_SECONDS
set /a "ELAPSED=END_SECONDS-START_SECONDS"
if %ELAPSED% LSS 0 set /a "ELAPSED+=86400"
>>"%STAGE_LOG%" echo -------------------- РЕЗУЛЬТАТ --------------------
>>"%STAGE_LOG%" echo Завершение: %date% %time%
>>"%STAGE_LOG%" echo Код: %STAGE_RC%
>>"%STAGE_LOG%" echo Время: %ELAPSED% сек.
if "%QUIET%"=="0" type "%STAGE_LOG%"
if not "%STAGE_RC%"=="0" goto stage_fail
echo [PASS] %STAGE_NAME% - %ELAPSED% сек., код 0
>>"%SUMMARY%" echo [PASS] %ID% %STAGE_NAME% - %ELAPSED% сек.
if "%NO_PAUSE%"=="0" pause
exit /b 0
:stage_skip
echo [SKIP] Этап отключён параметрами или пропущена обязательная проверка.
>"%STAGE_LOG%" echo [SKIP] %ID% %STAGE_NAME%
>>"%SUMMARY%" echo [SKIP] %ID% %STAGE_NAME%
exit /b 0
:stage_fail
if "%QUIET%"=="1" type "%STAGE_LOG%"
echo [FAIL] %STAGE_NAME% - код %STAGE_RC%, %ELAPSED% сек.
>>"%SUMMARY%" echo [FAIL] %ID% %STAGE_NAME% - код %STAGE_RC%, %ELAPSED% сек.
exit /b 1

:clock
set "CLOCK_VALUE=%time: =0%"
for /f "tokens=1-3 delims=:., " %%a in ("%CLOCK_VALUE%") do set /a "CLOCK_S=(1%%a %% 100)*3600+(1%%b %% 100)*60+(1%%c %% 100)"
set "%~1=%CLOCK_S%"
exit /b 0

:docs_prompt
if "%OPEN_DOCS%"=="1" goto open_docs
if "%NO_PAUSE%"=="1" exit /b 0
choice /C YN /M "Открыть документацию в браузере"
if errorlevel 2 exit /b 0
if not errorlevel 1 exit /b 0
:open_docs
start "" "%CD%\build\docs\html\index.html"
if errorlevel 1 echo [WARN] Не удалось открыть браузер.
exit /b 0

:task_01
echo Корень проекта: "%CD%"
for %%T in (cmake ninja ctest) do (
    call :tool %%T
    if errorlevel 1 exit /b 1
)
if "%SKIP_FORMAT%"=="0" (
    call :tool clang-format
    if errorlevel 1 exit /b 1
    where certutil.exe || exit /b 1
)
if "%SKIP_TIDY%"=="0" (
    call :tool clang-tidy
    if errorlevel 1 exit /b 1
)
if "%SKIP_DOCS%"=="0" (
    call :tool doxygen
    if errorlevel 1 exit /b 1
)
if "%SKIP_DRM%"=="0" (
    where drmemory.exe || exit /b 1
)
if "%SKIP_GDB%"=="0" (
    call :tool gdb
    if errorlevel 1 exit /b 1
)
if "%SKIP_GIT%"=="0" (
    call :tool git
    if errorlevel 1 exit /b 1
    git.exe rev-parse --is-inside-work-tree || exit /b 1
)
echo Параметры сборки:
for %%F in ("config\BUILD_TYPE.txt" "config\C_FLAGS.txt" "config\CXX_FLAGS.txt" "config\LINK_FLAGS.txt") do (
    echo %%F
    if exist "%%~F" (type "%%~F" & echo.) else echo [INFO] CMake применит значение по умолчанию.
)
exit /b 0

:tool
echo --- %~1 ---
where "%~1.exe" || exit /b 1
%~1.exe --version
if not "%errorlevel%"=="0" exit /b 1
exit /b 0

:task_02
if not exist "build" (
    echo Старого каталога build нет.
    exit /b 0
)
rem Не обходить/удалять build, если это ссылка.
dir /b /al "." 2>nul | findstr /i /x /c:"build" >nul
if not errorlevel 1 (
    echo [FAIL] build - ссылка. Удалите или переместите её вручную.
    exit /b 1
)
echo Файлы, запланированные к удалению:
dir /b /s /a-d "build" 2>nul
echo Каталоги, запланированные к удалению:
dir /b /s /ad "build" 2>nul
rmdir /s /q "build"
if exist "build" (
    echo [FAIL] build не удалён полностью.
    exit /b 1
)
echo build удалён.
exit /b 0

:task_03
mkdir "build" || exit /b 1
echo Создан каталог "%CD%\build"
exit /b 0
:task_04
call "scripts\clangformat.bat"
exit /b %errorlevel%
:task_05
cmake.exe -S . -B build -G Ninja -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DBUILD_TESTING=ON
set "TOOL_RC=%errorlevel%"
if not "%TOOL_RC%"=="0" exit /b %TOOL_RC%
if not exist "build\compile_commands.json" exit /b 1
exit /b 0
:task_06
cmake.exe --build build --verbose
set "TOOL_RC=%errorlevel%"
if not "%TOOL_RC%"=="0" exit /b %TOOL_RC%
if not exist "build\bin\PaperGoose_Code.exe" exit /b 1
dir "build\bin\PaperGoose_Code.exe"
exit /b 0
:task_07
call "scripts\clangtidy.bat"
exit /b %errorlevel%
:task_08
call "scripts\doxygen.bat"
exit /b %errorlevel%
:task_09
call "scripts\drmemory.bat"
exit /b %errorlevel%
:task_10
call "scripts\gdb.bat"
exit /b %errorlevel%
:task_11
ctest.exe --test-dir build -V --output-on-failure --no-tests=error
exit /b %errorlevel%
:task_12
if not exist "build\bin\PaperGoose_Code.exe" exit /b 1
echo Запуск: "%CD%\build\bin\PaperGoose_Code.exe"
"build\bin\PaperGoose_Code.exe"
set "APP_RC=%errorlevel%"
echo Код возврата приложения: %APP_RC%
exit /b %APP_RC%
:task_13
if "%NO_COMMIT%"=="1" (
    call "scripts\git.bat" -Auto -NoCommit
) else (
    call "scripts\git.bat" -Auto
)
exit /b %errorlevel%
