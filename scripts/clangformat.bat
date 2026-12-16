@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul

cls

echo ФОРМАТИРОВАНИЕ ФАЙЛОВ C/C++
echo.

set "FORMATTED=0"
set "FAILED=0"

rem Поиск всех файлов C/C++ в каталогах inc и src (рекурсивно)
for /r "inc" %%F in (*.c *.h) do (
    echo Форматирование: %%F
    clang-format -i -style=file "%%F"
    if errorlevel 1 (
        echo   ОШИБКА: %%F
        set /a FAILED+=1
    ) else (
        set /a FORMATTED+=1
    )
)

for /r "src" %%F in (*.c *.h *.cpp *.hpp *.cc *.hh *.cxx *.hxx) do (
    echo Форматирование: %%F
    clang-format -i -style=file "%%F"
    if errorlevel 1 (
        echo   ОШИБКА: %%F
        set /a FAILED+=1
    ) else (
        set /a FORMATTED+=1
    )
)

echo.
echo Отформатировано файлов: !FORMATTED!
if !FAILED! gtr 0 (
    echo Файлов с ошибками: !FAILED!
    endlocal
    exit /b 1
)

echo.
echo ФОРМАТИРОВАНИЕ ЗАВЕРШЕНО
endlocal