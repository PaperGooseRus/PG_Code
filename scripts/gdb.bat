@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0.." || exit /b 4
echo === ДИАГНОСТИКА В GDB ===
where gdb.exe || (echo [FAIL] GDB отсутствует в PATH. & exit /b 4)
gdb.exe --version || exit /b 4
set "APP=%CD%\build\bin\PaperGoose_Code.exe"
if not exist "%APP%" (echo [FAIL] Сначала соберите программу. & exit /b 4)
echo Программа: "%APP%"
echo Проверяем завершение процесса под отладчиком, а не бизнес-логику.
rem При аварии процесс не завершится нормально; печатаем стек, возвращаем 4.
if not exist "logs" (
    mkdir "logs" || exit /b 4
)
set "GDB_COMMANDS=%CD%\logs\gdb_%RANDOM%_%RANDOM%.cmds"
>"%GDB_COMMANDS%" echo set pagination off
>>"%GDB_COMMANDS%" echo run
>>"%GDB_COMMANDS%" echo if $_isvoid^($_exitcode^)
>>"%GDB_COMMANDS%" echo thread apply all bt
>>"%GDB_COMMANDS%" echo quit 4
>>"%GDB_COMMANDS%" echo end
gdb.exe --batch --nx --return-child-result -x "%GDB_COMMANDS%" --args "%APP%"
set "GDB_RC=%errorlevel%"
echo Код GDB или дочернего процесса: %GDB_RC%
if not "%GDB_RC%"=="0" (echo [FAIL] Отладочная проверка не пройдена. & exit /b 4)
echo [PASS] Программа нормально завершилась под GDB.
exit /b 0
