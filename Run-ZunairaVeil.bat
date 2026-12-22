@echo off
rem Zunaira Veil launcher - asks for Administrator, then opens the menu
set "ZB=%~dp0ZunairaVeil.ps1"
powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -File \"' + $env:ZB + '\"')"
