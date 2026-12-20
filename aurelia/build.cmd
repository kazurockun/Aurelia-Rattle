@echo off
setlocal
pushd "%~dp0" || exit /b 1
call "C:\Program Files\Microsoft Visual Studio\18\Community\VC\Auxiliary\Build\vcvars64.bat"
if errorlevel 1 goto failed
if not exist "build\" mkdir build
if not exist "build\" goto failed
cl /nologo /std:c++17 /EHsc /O2 /W4 /Fo:build\renderer.obj /Fe:build\Aurelia.exe renderer.cpp d3d11.lib d3dcompiler.lib
if errorlevel 1 goto failed
popd
exit /b 0
:failed
popd
exit /b 1
