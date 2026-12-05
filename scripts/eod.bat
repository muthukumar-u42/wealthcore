@echo off
rem SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
rem ILLUSTRATIVE local runtime launcher (SRS 04 section 8). Linux equivalent: runtime/launch/ eod.sh
rem Runs the DAILY stream for the current business date (or %1) and rolls the date.
setlocal
cd /d "%~dp0.."
set BD=%1
if "%BD%"=="" for /f %%d in ('python runtime\wcrun.py bdate') do set BD=%%d
python runtime\wcrun.py days %BD% %BD%
exit /b %ERRORLEVEL%
