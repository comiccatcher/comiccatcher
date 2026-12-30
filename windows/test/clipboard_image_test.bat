@echo off
rem Builds and runs clipboard_image_test.cpp with Visual Studio's C++ tools
rem (the newest installed, found by vswhere), in a scratch folder.
setlocal
for /f "usebackq delims=" %%i in (`"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -property installationPath`) do set VS=%%i
call "%VS%\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
set HERE=%~dp0
set OUT=%TEMP%\clipboard_image_test
if not exist "%OUT%" mkdir "%OUT%"
cl /nologo /EHsc /W4 /std:c++17 /Fo"%OUT%\\" /Fe"%OUT%\clipboard_image_test.exe" "%HERE%clipboard_image_test.cpp" "%HERE%..\runner\clipboard_image.cpp" user32.lib gdi32.lib || exit /b 1
"%OUT%\clipboard_image_test.exe"
