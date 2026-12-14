@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"
set "LOG=%~dp0build_log.txt"

where flutter >nul 2>nul
if %errorlevel%==0 (
  set "FLUTTER=flutter"
) else (
  set "FLUTTER=C:\Development\flutter\bin\flutter.bat"
)

echo === Build gestartet %date% %time% === > "%LOG%"
echo Flutter: %FLUTTER% >> "%LOG%"

echo [1/6] Flutter-Version pruefen ...
call "%FLUTTER%" --version >> "%LOG%" 2>&1
if errorlevel 1 goto :fail

echo [2/6] Plattform-Dateien fuer Android und Windows anlegen ...
call "%FLUTTER%" create --platforms=android,windows --org de.example --project-name robot_arm_remote . >> "%LOG%" 2>&1
if errorlevel 1 goto :fail
if exist "test\widget_test.dart" del "test\widget_test.dart"

rem Fenstertitel "Roboterarm" statt "robot_arm_remote"
powershell -NoProfile -Command "(Get-Content 'windows\runner\main.cpp' -Raw) -replace 'L\"robot_arm_remote\"','L\"Roboterarm\"' | Set-Content 'windows\runner\main.cpp' -NoNewline" >> "%LOG%" 2>&1

echo [3/6] Pakete laden ...
call "%FLUTTER%" pub get >> "%LOG%" 2>&1
if errorlevel 1 goto :fail

echo [4/6] Windows-App bauen (dauert beim ersten Mal einige Minuten) ...
echo. >> "%LOG%"
echo === flutter build windows === >> "%LOG%"
call "%FLUTTER%" build windows --release >> "%LOG%" 2>&1
set "WIN_RC=%errorlevel%"

echo [5/6] Android-APK bauen (dauert beim ersten Mal einige Minuten) ...
echo. >> "%LOG%"
echo === flutter build apk === >> "%LOG%"
call "%FLUTTER%" build apk --release >> "%LOG%" 2>&1
set "APK_RC=%errorlevel%"

echo [6/6] Ergebnisse nach dist kopieren ...
if not exist dist mkdir dist
if "%WIN_RC%"=="0" (
  xcopy /E /I /Y "build\windows\x64\runner\Release" "dist\Windows" >nul
)
if "%APK_RC%"=="0" (
  copy /Y "build\app\outputs\flutter-apk\app-release.apk" "dist\Roboterarm.apk" >nul
)

echo. >> "%LOG%"
echo === Ergebnis: Windows=%WIN_RC% APK=%APK_RC% (0 = OK) === >> "%LOG%"
echo.
if "%WIN_RC%"=="0" (echo Windows: OK  -^> dist\Windows\robot_arm_remote.exe) else (echo Windows: FEHLER - siehe build_log.txt)
if "%APK_RC%"=="0" (echo Android: OK  -^> dist\Roboterarm.apk) else (echo Android: FEHLER - siehe build_log.txt)
echo.
pause
exit /b 0

:fail
echo.
echo Abbruch - Details in build_log.txt
echo === ABBRUCH === >> "%LOG%"
pause
exit /b 1
