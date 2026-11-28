@echo off
REM Builds dist\Claude Manager Setup 1.0.0.exe. Needs Node.js 22+ (https://nodejs.org) and internet access.
call npm install || exit /b 1
call npm run check || exit /b 1
call npm test || exit /b 1
call npm run dist || exit /b 1
echo.
echo Installer written to the dist folder.
