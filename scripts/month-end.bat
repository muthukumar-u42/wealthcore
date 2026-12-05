@echo off
rem SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
rem ILLUSTRATIVE local runtime launcher (SRS 04 section 8). Linux equivalent: runtime/launch/ month-end.sh
rem Runs every business day from the current date through %1 (default 20260331), so the
rem month_end jobs (ADVACCR, GLXADV) fire on the last business day.
setlocal
cd /d "%~dp0.."
set TO=%1
if "%TO%"=="" set TO=20260331
for /f %%d in ('python runtime\wcrun.py bdate') do set BD=%%d
python runtime\wcrun.py days %BD% %TO%
exit /b %ERRORLEVEL%
