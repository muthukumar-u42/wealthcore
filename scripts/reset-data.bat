@echo off
rem SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
rem ILLUSTRATIVE local runtime launcher (SRS 04 section 8). Linux equivalent: runtime/launch/ reset-data.sh
rem Reloads the synthetic golden data set (SRS 05): rebuilds COBOL, wipes work\, re-seeds VSAM/GDGs,
rem and reloads the PostgreSQL schemas when psql is on PATH.
setlocal
cd /d "%~dp0.."
python runtime\wcbuild.py all || exit /b 8
if exist work rmdir /s /q work
python runtime\wcrun.py init --bdate 20260316
exit /b %ERRORLEVEL%
