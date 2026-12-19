@echo off
rem ===================================================================
rem run_quartus.bat - starts the Intel Cyclone V runs (Quartus Prime Lite)
rem Double-click this file. It finds quartus_sh.exe and runs
rem scripts\quartus_run.tcl. Results: folder results_quartus
rem ===================================================================
cd /d "%~dp0"
set "QSH="
if defined QUARTUS_ROOTDIR if exist "%QUARTUS_ROOTDIR%\bin64\quartus_sh.exe" set "QSH=%QUARTUS_ROOTDIR%\bin64\quartus_sh.exe"
if not defined QSH for /d %%D in (C:\altera_lite\* C:\intelFPGA_lite\* C:\altera\* D:\altera_lite\* D:\intelFPGA_lite\*) do if exist "%%D\quartus\bin64\quartus_sh.exe" set "QSH=%%D\quartus\bin64\quartus_sh.exe"
if not defined QSH (
  echo.
  echo Quartus was not found. Open this file in Notepad and replace the line
  echo     set "QSH="
  echo by the full path of quartus_sh.exe, for example
  echo     set "QSH=C:\altera_lite\25.1std\quartus\bin64\quartus_sh.exe"
  pause
  exit /b 1
)
echo Using "%QSH%"
echo Started %date% %time%. Do not close this window. Expected time: 2 to 4 hours.
"%QSH%" -t scripts\quartus_run.tcl
echo Finished %date% %time%.
pause
