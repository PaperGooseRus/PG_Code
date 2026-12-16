@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul

cls

echo ПРОВЕРКА ПРОГРАММЫ (Dr. Memory)
echo.

rem Поиск исполняемого файла в build
set "EXE_PATH="
for /r "build" %%F in (*.exe) do (
    if not defined EXE_PATH set "EXE_PATH=%%F"
)

if not defined EXE_PATH (
    echo ОШИБКА: исполняемый файл .exe не найден в build
    echo Сначала выполните сборку проекта
    endlocal
    exit /b 3
)

rem Создаём каталог для логов, если его нет
if not exist "build\drmemory" mkdir "build\drmemory"
if errorlevel 1 (
    echo ОШИБКА: не удалось создать каталог build\drmemory
    endlocal
    exit /b 3
)

echo Запуск Dr. Memory для: !EXE_PATH!
echo.

drmemory -batch -logdir "build\drmemory" -- "!EXE_PATH!"
set "DRMEM_EXIT=!errorlevel!"

echo.
if !DRMEM_EXIT! neq 0 (
    echo ОБНАРУЖЕНЫ ОШИБКИ Dr. Memory (код: !DRMEM_EXIT!)
    echo Отчёт: build\drmemory\DrMemory-*.000\results.txt
    endlocal
    exit /b 3
)

echo ОШИБКИ Dr. Memory НЕ ОБНАРУЖЕНЫ
endlocal