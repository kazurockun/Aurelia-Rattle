@echo off
setlocal
pushd "%~dp0" || exit /b 1
call build.cmd
if errorlevel 1 goto done
echo Rendering Aurelia...
"build\Aurelia.exe" final
:done
set "result=%errorlevel%"
popd
exit /b %result%
