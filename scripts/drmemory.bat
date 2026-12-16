@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0.." || exit /b 3
echo === ДИАГНОСТИКА ПАМЯТИ (Dr. Memory) ===
where drmemory.exe || (echo [FAIL] Dr. Memory не установлен или отсутствует в PATH. & exit /b 3)
set "APP=%CD%\build\bin\PaperGoose_Code.exe"
if not exist "%APP%" (echo [FAIL] Сначала соберите приложение. & exit /b 3)
set "REPORT=%CD%\logs\drmemory\run_%RANDOM%_%RANDOM%"
mkdir "%REPORT%" || exit /b 3
echo Программа: "%APP%"
echo Каталог отчётов: "%REPORT%"
echo Команда: drmemory -batch -exit_code_if_errors 3 -logdir "%REPORT%" -- "%APP%"
drmemory.exe -batch -exit_code_if_errors 3 -logdir "%REPORT%" -- "%APP%"
set "DR_RC=%errorlevel%"
echo Код Dr. Memory: %DR_RC%
set "REPORT_FOUND=0"
set "REPORT_COMPLETE=0"
for /r "%REPORT%" %%F in (results.txt) do if exist "%%F" call :report "%%~fF"
if not "%DR_RC%"=="0" (echo [FAIL] Ошибки памяти, приложения или инструмента. & exit /b 3)
if "%REPORT_FOUND%"=="0" (echo [FAIL] Нет свежего results.txt. & exit /b 3)
if not "%REPORT_FOUND%"=="%REPORT_COMPLETE%" (echo [FAIL] Отчёт не содержит итогового раздела. & exit /b 3)
echo [PASS] Dr. Memory не сообщил ошибок; свежий отчёт найден.
exit /b 0
:report
set /a "REPORT_FOUND+=1"
echo Отчёт: "%~1"
type "%~1"
findstr /i /l /c:"ERRORS FOUND:" "%~1" >nul
if not errorlevel 1 set /a "REPORT_COMPLETE+=1"
exit /b 0
