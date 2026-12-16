@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul

cls

echo ОЧИСТКА ДИРЕКТОРИИ СБОРКИ
if exist build (
    rmdir /s /q build
    if errorlevel 1 (
        echo ОШИБКА УДАЛЕНИЯ ДИРЕКТОРИИ build
        exit /b 1
    )
) else (
    echo Директория build не существует, пропуск
)
pause
cls

echo СОЗДАНИЕ ДИРЕКТОРИИ СБОРКИ
mkdir build
if errorlevel 1 (
    echo ОШИБКА ПРИ СОЗДАНИИ ДИРЕКТОРИИ build
    exit /b 1
)
pause
cls

echo ФОРМАТИРОВАНИЕ КОДА
if not exist ".\scripts\clangformat.bat" (
    echo ОШИБКА: скрипт clangformat.bat не найден
    exit /b 1
)
call .\scripts\clangformat.bat
if errorlevel 1 (
    echo ОШИБКА clang-format
    exit /b 1
)
echo.
pause
cls

echo СБОРКА ПРОЕКТА
echo.
echo КОНФИГУРАЦИЯ CMake
call cmake -S . -B build -G Ninja -DCMAKE_EXPORT_COMPILE_COMMANDS=ON
if errorlevel 1 (
    echo ОШИБКА конфигурации CMake
    exit /b 1
)
echo.
echo СБОРКА ПРОЕКТА
call cmake --build build
if errorlevel 1 (
    echo ОШИБКА сборки проекта
    exit /b 1
)
pause
cls

echo СТАТИЧЕСКИЙ АНАЛИЗ КОДА (clang-tidy)
if not exist ".\scripts\clangtidy.bat" (
    echo ОШИБКА: скрипт clangtidy.bat не найден
    exit /b 2
)
call .\scripts\clangtidy.bat
if errorlevel 2 (
    echo ОШИБКА clang-tidy
    exit /b 2
)
echo.
pause
cls

echo ГЕНЕРАЦИЯ ДОКУМЕНТАЦИИ DOXYGEN
if not exist ".\scripts\doxygen.bat" (
    echo ОШИБКА: скрипт doxygen.bat не найден
    exit /b 1
)
call .\scripts\doxygen.bat
if errorlevel 1 (
    echo ОШИБКА Doxygen
    exit /b 1
)
echo.
pause
cls

::echo ПРОВЕРКА ПРОГРАММЫ
::if not exist ".\scripts\drmemory.bat" (
::    echo ОШИБКА: скрипт drmemory.bat не найден
::    exit /b 3
::)
::call .\scripts\drmemory.bat
::if errorlevel 3 (
::    echo ОШИБКА DrMemory
::    exit /b 3
::)
::echo.
::echo ПРОВЕРКА ЛОГИКИ
::if not exist ".\scripts\gdb.bat" (
::    echo ОШИБКА: скрипт gdb.bat не найден
::    exit /b 4
::)
::call .\scripts\gdb.bat
::if errorlevel 4 (
::    echo ОШИБКА GDB
::    exit /b 4
::)
::pause
::cls

echo РАБОТА С GIT
if not exist ".\scripts\git.bat" (
    echo ОШИБКА: скрипт git.bat не найден
    exit /b 1
)
call .\scripts\git.bat
if errorlevel 1 (
    echo ОШИБКА Git
    exit /b 1
)
pause
cls

echo СКРИПТ УСПЕШНО ЗАВЕРШЁН
endlocal