@echo off
rem Invaze nad Lhotou - spusteni pod Windows (navod: docs/WINDOWS.md)
rem Pouziti:  spustit_windows.bat                 hlavni menu
rem           spustit_windows.bat -- --start=let  rovnou na misto (vypis mist: -- --start=list)
rem Godot 4.7.x: nastav promennou GODOT na cestu k Godot_v4.7.x-stable_win64.exe,
rem nebo dej rozbaleny Godot do teto slozky nebo do slozky nad ni.
setlocal
cd /d "%~dp0"

set "GD=%GODOT%"
if not defined GD for %%F in ("%~dp0Godot*_console.exe" "%~dp0..\Godot*_console.exe" "%~dp0Godot*.exe" "%~dp0..\Godot*.exe") do if not defined GD set "GD=%%~fF"
if not defined GD for /f "delims=" %%P in ('where godot 2^>nul') do if not defined GD set "GD=%%P"
if not defined GD (
	echo Nenasel jsem Godot 4.7.
	echo Stahni "Godot Engine 4.7.x - Windows 64-bit" ^(ne .NET^) z https://godotengine.org/download/windows/
	echo a rozbal ho do teto slozky, nebo nastav promennou GODOT na cestu k exe.
	pause
	exit /b 1
)

rem Hra bez okna konzole, import s konzoli (je videt prubeh)
set "GDGUI=%GD:_console.exe=.exe%"
if not exist "%GDGUI%" set "GDGUI=%GD%"

if not exist ".godot\imported" (
	echo Prvni spusteni: Godot importuje modely, textury a zvuky. Trva to nekolik minut, jen jednou.
	"%GD%" --headless --path . --import
	if not exist ".godot\imported" (
		echo Import se nepovedl. Zkus otevrit projekt v editoru Godotu ^(Import - project.godot^) a pak spust tento soubor znovu.
		pause
		exit /b 1
	)
)

start "" "%GDGUI%" --path . %*
