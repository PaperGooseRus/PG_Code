@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
cd /d "%~dp0.." || exit /b 1
echo === ГЕНЕРАЦИЯ ДОКУМЕНТАЦИИ DOXYGEN ===
if not exist "Doxyfile" (echo [FAIL] Файл Doxyfile не найден. & exit /b 1)
where doxygen.exe || (echo [FAIL] Добавьте Doxygen в PATH. & exit /b 1)
doxygen.exe --version || exit /b 1
if not exist "build\" (
    mkdir "build" || exit /b 1
)
echo Конфигурация: "%CD%\Doxyfile"
echo Результат:    "%CD%\build\docs\html\index.html"
rem Старый index.html не должен маскировать неудачную генерацию.
if exist "build\docs\html\index.html" del /q "build\docs\html\index.html"
if exist "build\docs\html\index.html" (echo [FAIL] Старый индекс не удалён. & exit /b 1)
doxygen.exe "Doxyfile"
set "DOC_RC=%errorlevel%"
echo Код Doxygen: %DOC_RC%
if not "%DOC_RC%"=="0" exit /b %DOC_RC%
if not exist "build\docs\html\index.html" (
    echo [FAIL] index.html отсутствует. Проверьте OUTPUT_DIRECTORY и GENERATE_HTML.
    exit /b 1
)
echo [PASS] Документация сгенерирована: "%CD%\build\docs\html\index.html"
if /i "%~1"=="-Open" start "" "%CD%\build\docs\html\index.html"
exit /b 0
