@echo off
setlocal
cd /d "%~dp0"
if not exist "%~dp0tools\Connect-Windows.ps1" (
  echo VEKAID Connect: missing script. Extract the complete verified archive first.
  pause
  exit /b 2
)
powershell.exe -NoProfile -STA -File "%~dp0tools\Connect-Windows.ps1"
set "VEKAID_EXIT=%errorlevel%"
if "%VEKAID_EXIT%"=="0" exit /b 0
echo.
echo VEKAID Connect could not start. Code %VEKAID_EXIT%.
echo If Windows reports not digitally signed, the script was blocked before opening.
echo Do not change execution policy or use Bypass.
echo Verify the archive and script against the official VEKAID repository.
echo If your PC uses RemoteSigned, Windows file Properties may offer Unblock
echo for the verified script only. For AllSigned or managed PCs, contact the administrator.
echo.
powershell.exe -NoProfile -Command "Get-ExecutionPolicy -List"
echo.
echo Microsoft help: https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_execution_policies
echo French: verifiez le fichier officiel et la strategie Windows. Ne desactivez pas les protections.
pause
exit /b %VEKAID_EXIT%
