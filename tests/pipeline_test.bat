@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
set "PROJECT=%~dp0.."
set "TESTROOT=%TEMP%\PaperGoose pipeline test_%RANDOM%_%RANDOM%"
mkdir "%TESTROOT%" || exit /b 1
cd /d "%TESTROOT%" || exit /b 1
for %%F in (build.bat CMakeLists.txt Doxyfile .clang-format .clang-tidy .gitignore main.cpp) do (
    copy /y "%PROJECT%\%%F" "%%F" >nul || goto fail
)
for %%D in (config scripts src inc) do (
    xcopy "%PROJECT%\%%D" "%%D\" /s /e /i /q /y >nul || goto fail
)
git.exe init -q || goto fail
git.exe config user.name "PaperGoose Test" || goto fail
git.exe config user.email "papergoose-test@example.invalid" || goto fail
git.exe config commit.gpgsign false || goto fail
git.exe add -A || goto fail
git.exe commit -qm initial || goto fail
mkdir logs || goto fail
copy /b /y config\RC.txt logs\initial.rc >nul || goto fail

echo === TEST 1: skipped mandatory checks must not update RC or commit ===
call build.bat -NoPause -Quiet -SkipFormat -SkipTidy -SkipDocs -NoRun
if errorlevel 1 goto fail
fc /b config\RC.txt logs\initial.rc >nul || goto fail
git.exe diff --exit-code -- config/ || goto fail
set "SKIP_CONFIRMED=0"
for /r logs %%F in (summary.txt) do if exist "%%F" call :check_skip "%%~fF"
if not "%SKIP_CONFIRMED%"=="1" goto fail

echo === TEST 2: intentional compilation failure must block versioning ===
>src\forced_error.cpp echo #error PaperGoose pipeline regression test
call build.bat -NoPause -Quiet
if not errorlevel 1 goto fail
fc /b config\RC.txt logs\initial.rc >nul || goto fail
git.exe diff --exit-code -- config/ || goto fail
set "FAIL_CONFIRMED=0"
for /r logs %%F in (summary.txt) do if exist "%%F" call :check_failure "%%~fF"
if not "%FAIL_CONFIRMED%"=="1" goto fail
echo [PASS] Pipeline failure and skip scenarios passed.
cd /d "%TEMP%"
rmdir /s /q "%TESTROOT%"
exit /b 0

:check_skip
findstr /b /l /c:"[SKIP] 13" "%~1" >nul
if not errorlevel 1 set "SKIP_CONFIRMED=1"
exit /b 0
:check_failure
findstr /b /l /c:"[FAIL] 06" "%~1" >nul
if errorlevel 1 exit /b 0
findstr /b /l /c:"[NOT RUN] Этап 13" "%~1" >nul
if not errorlevel 1 set "FAIL_CONFIRMED=1"
exit /b 0
:fail
echo [FAIL] Test repository retained: "%TESTROOT%"
exit /b 1
