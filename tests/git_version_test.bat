@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
rem Runs in a disposable repository, never in the user's project.
set "PROJECT=%~dp0.."
set "TESTROOT=%TEMP%\PaperGoose git test_%RANDOM%_%RANDOM%"
mkdir "%TESTROOT%" || exit /b 1
cd /d "%TESTROOT%" || exit /b 1
mkdir scripts || goto fail
mkdir config || goto fail
mkdir build\bin\config || goto fail
copy /y "%PROJECT%\scripts\git.bat" scripts\git.bat >nul || goto fail
git.exe init -q || goto fail
git.exe config user.name "PaperGoose Test" || goto fail
git.exe config user.email "papergoose-test@example.invalid" || goto fail
git.exe config commit.gpgsign false || goto fail
git.exe config core.hooksPath .git/hooks || goto fail
> .gitignore echo /logs/
>>.gitignore echo /build/
>config\MAJOR.txt echo 1
>config\MINOR.txt echo 2
>config\PATCH.txt echo 3
>config\RC.txt echo 08
copy /y config\RC.txt build\bin\config\RC.txt >nul || goto fail
>example.cpp echo // first version
git.exe add -A || goto fail
git.exe commit -qm initial || goto fail

echo === TEST 1: unchanged code, RC 08 to 9, no commit ===
call scripts\git.bat -Auto || goto fail
call :expect 9 1 || goto fail

echo === TEST 2: config-only change, RC 9 to 10, no commit ===
>config\PATCH.txt echo 4
call scripts\git.bat -Auto || goto fail
call :expect 10 1 || goto fail

echo === TEST 3: code change, RC 10 to 11, versioned commit ===
>>example.cpp echo // change
call scripts\git.bat -Auto || goto fail
call :expect 11 2 || goto fail
git.exe log -1 --format=%%s | findstr /l /c:"1.2.4-RC11" >nul || goto fail

echo === TEST 4: failed hook, RC and preexisting staging restored ===
>staged.txt echo existing staging
git.exe add staged.txt || goto fail
>>example.cpp echo // failing commit
if not exist ".git\hooks\" mkdir ".git\hooks"
>".git\hooks\pre-commit" echo #!/bin/sh
>>".git\hooks\pre-commit" echo exit 1
call scripts\git.bat -Auto
if not errorlevel 1 goto fail
call :expect 11 2 || goto fail
git.exe diff --cached --name-only >"%TESTROOT%\logs\staging.txt" || goto fail
findstr /x /c:"staged.txt" "%TESTROOT%\logs\staging.txt" >nul || goto fail
findstr /x /c:"example.cpp" /c:"config/RC.txt" "%TESTROOT%\logs\staging.txt" >nul
if not errorlevel 1 goto fail
rem The failed transaction must leave a real binary backup of the index.
set "FOUND_INDEX_BACKUP=0"
for /r logs %%F in (index.backup) do if exist "%%F" set "FOUND_INDEX_BACKUP=1"
if not "%FOUND_INDEX_BACKUP%"=="1" goto fail
del /q ".git\hooks\pre-commit"

echo === TEST 5: -NoCommit with changed code updates RC only ===
call scripts\git.bat -Auto -NoCommit || goto fail
call :expect 12 2 || goto fail

echo === TEST 6: invalid RC fails without modification ===
>config\RC.txt echo 1+2
call scripts\git.bat -Auto
if not errorlevel 1 goto fail
findstr /x /l /c:"1+2" config\RC.txt >nul || goto fail
findstr /x /l /c:"12" build\bin\config\RC.txt >nul || goto fail

echo === TEST 7: missing binary RC is recreated ===
>config\RC.txt echo 12
del /q "build\bin\config\RC.txt" || goto fail
call scripts\git.bat -Auto -NoCommit || goto fail
call :expect 13 2 || goto fail

echo [PASS] All Git/RC scenarios passed.
cd /d "%TEMP%"
rmdir /s /q "%TESTROOT%"
exit /b 0

:expect
findstr /x /l /c:"%~1" config\RC.txt >nul || exit /b 1
fc /b config\RC.txt build\bin\config\RC.txt >nul || exit /b 1
set "COMMITS="
for /f "delims=" %%N in ('git.exe rev-list --count HEAD') do set "COMMITS=%%N"
if not "%COMMITS%"=="%~2" exit /b 1
exit /b 0
:fail
echo [FAIL] Test repository retained: "%TESTROOT%"
exit /b 1
