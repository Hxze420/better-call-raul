@echo off
setlocal
echo Better call Raul - uninstall
echo.
set /p "VODKA=VODKA folder (the one with vodka.exe): "
set "VODKA=%VODKA:"=%"
if not exist "%VODKA%\vodka.exe" (
  echo No vodka.exe in "%VODKA%".
  goto end
)
if exist "%VODKA%\scripts\raul.luau" del "%VODKA%\scripts\raul.luau"
if exist "%VODKA%\scripts\raul" rmdir /s /q "%VODKA%\scripts\raul"
echo Removed.
:end
echo.
pause
