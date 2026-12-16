@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul

cls

echo ГЕНЕРАЦИЯ ДОКУМЕНТАЦИИ DOXYGEN
echo.

if not exist ".\Doxyfile" (
    echo ОШИБКА: файл Doxyfile не найден
    endlocal
    exit /b 1
)

where doxygen >nul 2>nul
if errorlevel 1 (
    echo ОШИБКА: doxygen не найден в PATH
    echo Установите Doxygen и добавьте его в PATH
    endlocal
    exit /b 1
)

rem Убедимся, что каталог build существует
if not exist "build" mkdir build

call doxygen .\Doxyfile
if errorlevel 1 (
    echo ОШИБКА генерации документации Doxygen
    endlocal
    exit /b 1
)

if not exist "build\docs\html\index.html" (
    echo ОШИБКА: документация не найдена в build\docs\html\index.html
    echo Проверьте параметр OUTPUT_DIRECTORY в Doxyfile
    endlocal
    exit /b 1
)

echo.
echo Документация сгенерирована: build\docs\html\index.html
endlocal