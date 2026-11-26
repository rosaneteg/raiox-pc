@echo off
chcp 65001 >nul
title Raio-X do PC
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0RaioX-do-PC.ps1"
if errorlevel 1 pause
