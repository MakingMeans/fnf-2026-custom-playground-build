@echo off
rem Compila OfferingBox.exe (el programa de Raymond) y lo deja en assets\shared\data\raymond. Necesita Visual Studio 2019 con C++ y el SDK de WebView2
rem (Microsoft.Web.WebView2 de nuget.org) descomprimido en .claude\webview2\sdk. Solo hace falta si se cambia OfferingBox.cpp.
setlocal
cd /d "%~dp0"
set "SDK=%~dp0..\..\.claude\webview2\sdk\build\native"
set "OUT=%~dp0..\..\.claude\webview2\obj"
if not exist "%SDK%\include\WebView2.h" echo Falta el SDK de WebView2 en .claude\webview2\sdk & exit /b 1
if not exist "%OUT%" mkdir "%OUT%"
call "C:\Program Files (x86)\Microsoft Visual Studio\2019\Community\VC\Auxiliary\Build\vcvars64.bat" >nul
rc /nologo /fo "%OUT%\OfferingBox.res" OfferingBox.rc || exit /b 1
cl /nologo /EHsc /O1 /MT /W3 /std:c++17 /DUNICODE /D_UNICODE /I"%SDK%\include" /Fo"%OUT%\\" /Fe"%OUT%\OfferingBox.exe" OfferingBox.cpp "%OUT%\OfferingBox.res" /link /SUBSYSTEM:WINDOWS "%SDK%\x64\WebView2LoaderStatic.lib" user32.lib gdi32.lib ole32.lib shell32.lib shlwapi.lib advapi32.lib version.lib dwmapi.lib || exit /b 1
copy /y "%OUT%\OfferingBox.exe" "%~dp0..\..\assets\shared\data\raymond\OfferingBox.exe" >nul
echo OK
