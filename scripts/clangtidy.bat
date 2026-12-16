@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul

cls

echo СТАТИЧЕСКИЙ АНАЛИЗ ФАЙЛОВ C/C++ (clang-tidy)
echo.

rem Проверка наличия базы компиляции
if not exist "build\compile_commands.json" (
    echo ОШИБКА: не найден build\compile_commands.json
    echo Сначала выполните конфигурацию CMake с CMAKE_EXPORT_COMPILE_COMMANDS=ON
    endlocal
    exit /b 1
)

set "ANALYZED=0"
set "FAILED=0"

rem Анализ файлов в inc
for /r "inc" %%F in (*.c *.h) do (
    echo Анализ: %%F
    clang-tidy -p build --quiet "%%F"
    if errorlevel 1 (
        echo   ОШИБКА: %%F
        set /a FAILED+=1
    ) else (
        set /a ANALYZED+=1
    )
)

rem Анализ файлов в src
for /r "src" %%F in (*.c *.h *.cpp *.hpp *.cc *.hh *.cxx *.hxx) do (
    echo Анализ: %%F
    clang-tidy -p build --quiet "%%F"
    if errorlevel 1 (
        echo   ОШИБКА: %%F
        set /a FAILED+=1
    ) else (
        set /a ANALYZED+=1
    )
)

echo.
echo Проанализировано файлов: !ANALYZED!
if !FAILED! gtr 0 (
    echo Файлов с замечаниями/ошибками: !FAILED!
    endlocal
    exit /b 2
)

echo.
echo СТАТИЧЕСКИЙ АНАЛИЗ ЗАВЕРШЁН
endlocal