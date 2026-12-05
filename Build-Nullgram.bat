@echo off
title Nullgram builder
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-nullgram.ps1"
