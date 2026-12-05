@echo off
rem SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data
rem ILLUSTRATIVE local runtime launcher (SRS 04 section 8). Linux equivalent: runtime/launch/ java-up.sh
rem Builds the Java estate and starts the Spring Boot apps (wc-sp-ord on :8081).
rem ActiveMQ Artemis is not started yet (no messaging app built - see PROGRESS.md).
setlocal
cd /d "%~dp0..\java"
call mvn -q -B -DskipTests package || exit /b 8
start "wc-sp-ord" java -jar stored-procedure-wrappers\wc-sp-ord\target\wc-sp-ord-2.0.0-SNAPSHOT.jar
exit /b 0
