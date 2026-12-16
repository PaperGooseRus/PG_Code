@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0.." || exit /b 1
echo === СТАТИЧЕСКИЙ АНАЛИЗ C/C++ (clang-tidy) ===
where clang-tidy.exe || exit /b 2
if not exist "build\compile_commands.json" (echo [FAIL] Нет compile_commands.json. Сначала CMake. & exit /b 2)
if not exist "build\papergoose-sources.txt" (echo [FAIL] Нет списка единиц трансляции. Повторите конфигурацию CMake. & exit /b 2)
clang-tidy.exe --version || exit /b 2
set /a "ANALYZED=0,PASSED=0,FAILED=0,HEADERS=0,UNCOVERED=0"
echo Заголовки анализируются в контексте включающих их исходников.
for /f "usebackq delims=" %%F in ("build\papergoose-sources.txt") do call :analyze "%%F"
echo.
echo ----------------- СТАТИСТИКА -----------------
echo Проанализировано: %ANALYZED%
echo Без ошибок:      %PASSED%
echo С ошибками или замечаниями: %FAILED%
if %ANALYZED% EQU 0 exit /b 2
rem Проверка покрытия заголовков фактическими зависимостями Ninja.
echo.
echo === КОНТРОЛЬ ПОКРЫТИЯ ЗАГОЛОВКОВ ===
ninja.exe -C build -t deps >"build\header-deps.txt" 2>&1
if errorlevel 1 (
    type "build\header-deps.txt"
    echo [WARN] Покрытие заголовков не удалось определить.
    exit /b 2
)
if exist "inc\" for /r "inc" %%F in (*) do if exist "%%F" call :filter_header "%%~fF"
if exist "src\" for /r "src" %%F in (*) do if exist "%%F" call :filter_header "%%~fF"
echo Заголовков: %HEADERS%, без подтверждённого включения: %UNCOVERED%
echo Неподтверждённые заголовки не считаются проверенными и требуют внимания.
if %FAILED% GTR 0 exit /b 2
if %UNCOVERED% GTR 0 exit /b 2
exit /b 0

:analyze
set /a "ANALYZED+=1"
echo.
echo [%ANALYZED%] "%~1"
echo Команда: clang-tidy -p build --warnings-as-errors=* "%~1"
if not exist "%~1" (
    echo [FAIL] Исходник из списка CMake не найден.
    set /a "FAILED+=1"
    exit /b 0
)
clang-tidy.exe -p build --warnings-as-errors=* "%~1"
set "TIDY_RC=%errorlevel%"
echo Код: %TIDY_RC%
if not "%TIDY_RC%"=="0" (
    echo [FAIL] Ошибка анализа или замечания.
    set /a "FAILED+=1"
) else (
    echo [PASS] Анализ завершён без блокирующих диагностик.
    set /a "PASSED+=1"
)
exit /b 0

:filter_header
for %%E in (.h .hh .hpp .hxx) do if /i "%~x1"=="%%E" goto header
exit /b 0

:header
set /a "HEADERS+=1"
set "H=%~1"
set "SLASH=%H:\=/%"
findstr /i /l /e /c:"%H%" /c:"%SLASH%" "build\header-deps.txt" >nul
if not errorlevel 1 (
    echo [INCLUDED] "%H%"
    exit /b 0
)
rem MSYS/GCC могут выводить относительные зависимости.
set "ROOT=%CD%\"
setlocal EnableDelayedExpansion
set "REL=!H:%ROOT%=!"
set "REL_SLASH=!REL:\=/!"
findstr /i /l /e /c:"!REL!" /c:"!REL_SLASH!" "build\header-deps.txt" >nul
set "MATCH=!errorlevel!"
endlocal & set "MATCH=%MATCH%"
if "%MATCH%"=="0" (
    echo [INCLUDED] "%H%"
    exit /b 0
)
echo [WARN] Нет подтверждённой зависимости: "%H%"
set /a "UNCOVERED+=1"
exit /b 0
