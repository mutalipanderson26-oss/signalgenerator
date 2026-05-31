@echo off
set "GOWIN_ROOT=C:\Users\hang2024\Documents\Codex\Gowin_V1.9.12_x64"
set "GOWIN_HOME=%GOWIN_ROOT%"
set "PATH=%GOWIN_ROOT%\IDE\bin;%PATH%"
start "" "%GOWIN_ROOT%\IDE\bin\gw_ide.exe" "C:\Users\hang2024\Documents\Codex\gowin_ad_da_signal\Gowin_prj\Gowin_prj.gprj"
