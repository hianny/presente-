@echo off
rem Abre o presente. Bypass vale so para esta execucao e nao muda o computador.
start "" powershell.exe -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0arquivos\presente.ps1"
