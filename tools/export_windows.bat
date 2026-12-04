@echo off
rem Compila Rune & Roll para Windows Desktop y genera build\dist\runeandroll-windows.zip.
rem Busca Godot 4 en GODOT_BIN, Godot*_win64.exe local o godot-4/godot en PATH.
setlocal
cd /d "%~dp0\.."

set "ENGINE="
if defined GODOT_BIN if exist "%GODOT_BIN%" set "ENGINE=%GODOT_BIN%"
if not defined ENGINE (
  for /f "delims=" %%F in ('dir /b /o-n "Godot*_win64.exe" 2^>nul') do if not defined ENGINE set "ENGINE=%CD%\%%F"
)
if not defined ENGINE (
  for %%G in (godot-4.exe godot-4 godot.exe godot) do (
    where %%G >nul 2>&1 && if not defined ENGINE set "ENGINE=%%G"
  )
)
if not defined ENGINE (
  echo ERROR: No se encuentra Godot 4. Configura GODOT_BIN o coloca Godot*_win64.exe en la raiz del proyecto.
  exit /b 1
)

if not exist "build\dist\windows" mkdir "build\dist\windows"

echo Importando recursos y ejecutando pruebas...
"%ENGINE%" --headless --path "%CD%" --import >nul 2>&1
"%ENGINE%" --headless --path "%CD%" --script tests/test_reglas.gd || exit /b 1
"%ENGINE%" --headless --path "%CD%" --script tests/test_expedicion.gd || exit /b 1
"%ENGINE%" --headless --path "%CD%" --script tests/test_formas.gd || exit /b 1

echo Exportando Windows Desktop...
del /q "build\dist\windows\RuneAndRoll.exe" 2>nul
del /q "build\dist\runeandroll-windows.zip" 2>nul
"%ENGINE%" --headless --path "%CD%" --export-release "Windows Desktop" "build\dist\windows\RuneAndRoll.exe" || exit /b 1
if not exist "build\dist\windows\RuneAndRoll.exe" (
  echo ERROR: No se genero build\dist\windows\RuneAndRoll.exe
  exit /b 1
)

powershell -NoProfile -Command "Compress-Archive -Path 'build\dist\windows\RuneAndRoll.exe' -DestinationPath 'build\dist\runeandroll-windows.zip' -Force" || exit /b 1
echo OK: build\dist\runeandroll-windows.zip generado.
exit /b 0
