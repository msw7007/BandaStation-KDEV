@echo off
setlocal
rem The Python bootstrap uses Windows PowerShell. Load its default module paths.
set "PSModulePath="
call "%~dp0\tools\build\build.bat" --wait-on-error build-test-systems %*
