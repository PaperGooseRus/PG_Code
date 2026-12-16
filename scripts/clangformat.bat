@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0.." || exit /b 1
echo === ФОРМАТИРОВАНИЕ C/C++ (clang-format) ===
where clang-format.exe || exit /b 1
where certutil.exe || exit /b 1
if not exist ".clang-format" (echo [FAIL] .clang-format не найден. & exit /b 1)
clang-format.exe --version || exit /b 1
set "HASH_LOG=%TEMP%\papergoose_hash_%RANDOM%_%RANDOM%.txt"
set /a "FOUND=0,FORMATTED=0,CHANGED=0,UNCHANGED=0,FAILED=0"
for %%F in (main.c main.cpp) do if exist "%%F" call :format "%%~fF"
if exist "inc\" for /r "inc" %%F in (*) do if exist "%%F" call :filter "%%~fF"
if exist "src\" for /r "src" %%F in (*) do if exist "%%F" call :filter "%%~fF"
if exist "%HASH_LOG%" del /q "%HASH_LOG%"
echo.
echo ----------------- СТАТИСТИКА -----------------
echo Найдено:     %FOUND%
echo Успешно:     %FORMATTED%
echo Изменено:    %CHANGED%
echo Без правок:  %UNCHANGED%
echo Ошибок:      %FAILED%
if %FOUND% EQU 0 exit /b 1
if %FAILED% GTR 0 exit /b 1
exit /b 0

:filter
for %%E in (.c .cc .cpp .cxx .h .hh .hpp .hxx) do if /i "%~x1"=="%%E" goto format
exit /b 0

:format
set /a "FOUND+=1"
set "FILE=%~1"
set "HASH_BEFORE="
set "HASH_AFTER="
echo.
echo [%FOUND%] "%FILE%"
call :hash
if errorlevel 1 goto format_fail
set "HASH_BEFORE=%HASH%"
echo SHA-256 до:    %HASH_BEFORE%
echo Команда: clang-format -i -style=file "%FILE%"
clang-format.exe -i -style=file "%FILE%" || goto format_fail
call :hash
if errorlevel 1 goto format_fail
set "HASH_AFTER=%HASH%"
echo SHA-256 после: %HASH_AFTER%
set /a "FORMATTED+=1"
if /i "%HASH_BEFORE%"=="%HASH_AFTER%" (
    set /a "UNCHANGED+=1"
    echo [UNCHANGED] Без изменений.
) else (
    set /a "CHANGED+=1"
    echo [MODIFIED] Файл изменён.
)
exit /b 0
:format_fail
set /a "FAILED+=1"
echo [FAIL] Форматирование или вычисление SHA-256 не завершено: "%FILE%"
exit /b 0

:hash
set "HASH="
certutil.exe -hashfile "%FILE%" SHA256 >"%HASH_LOG%" 2>&1 || (
    type "%HASH_LOG%"
    exit /b 1
)
rem Заголовок и заключение certutil локализованы, строка SHA-256 нет.
for /f "usebackq skip=1 delims=" %%H in ("%HASH_LOG%") do if not defined HASH set "HASH=%%H"
if not defined HASH exit /b 1
set "HASH=%HASH: =%"
if "%HASH:~63,1%"=="" exit /b 1
if not "%HASH:~64%"=="" exit /b 1
echo(%HASH%| findstr /r /x "[0-9A-Fa-f][0-9A-Fa-f]*" >nul
if errorlevel 1 exit /b 1
exit /b 0
