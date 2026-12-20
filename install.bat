@echo off
setlocal
echo Better call Raul - install
echo.
set /p "VODKA=VODKA folder (the one with vodka.exe): "
set "VODKA=%VODKA:"=%"
if not exist "%VODKA%\vodka.exe" (
  echo No vodka.exe in "%VODKA%".
  goto end
)
if not exist "%VODKA%\scripts\lib\game_ui.luau" (
  echo VISE scripts not found in "%VODKA%\scripts". Install VISE first.
  goto end
)
if not exist "%VODKA%\scripts\raul" mkdir "%VODKA%\scripts\raul"
copy /y "%~dp0scripts\raul.luau" "%VODKA%\scripts\raul.luau" >nul || goto failed
copy /y "%~dp0scripts\raul\*.*" "%VODKA%\scripts\raul\" >nul || goto failed
echo Installed. Start the game and call Raul (phone contact, Raul app or F3).
goto end
:failed
echo Copying failed.
:end
echo.
pause
