@echo off

rem Defining constants.
set "VERSION=2"
set "OPEN_CODE_EXE_PATH=%LocalAppData%\Programs\ai.opencode.desktop\OpenCode.exe"
set "OLLAMA_APP_EXE_PATH=%LocalAppData%\Programs\Ollama\ollama app.exe"

rem Script entry point.
call :main "%~1"
goto :end

rem Defining subroutines.
:print_help_prompt
setlocal

echo USAGE:
echo     %~nx0 [OPTION]
echo.
echo DESCRIPTION:
echo     Automation script preparing a local environment
echo     for running Open Code with a locally hosted LLM powered by Ollama.
echo.
echo     Verifies that both required applications are installed before launching them.
echo.
echo OPTIONS:
echo     -v, --version
echo         Prints version of the script.
echo     -h, --help
echo         Prints this help prompt.
echo.
echo AUTHOR: Jakub Miodunka
echo VERSION: %VERSION%

endlocal
goto :eof

:check_if_ollama_installed
setlocal

echo [INFO] Checking if Ollama installed: PATH=[%OLLAMA_APP_EXE_PATH%]

if not exist "%OLLAMA_APP_EXE_PATH%" (
    echo [ERROR] File not found: PATH=[%OLLAMA_APP_EXE_PATH%]
    exit /b 1
)

echo [INFO] Ollama available: PATH=[%OLLAMA_APP_EXE_PATH%]

endlocal
goto :eof

:check_if_open_code_installed
setlocal

echo [INFO] Checking if Open Code installed: PATH=[%OPEN_CODE_EXE_PATH%]

if not exist "%OPEN_CODE_EXE_PATH%" (
    echo [ERROR] File not found: PATH=[%OPEN_CODE_EXE_PATH%]
    exit /b 2
)

echo [INFO] Open Code available: PATH=[%OPEN_CODE_EXE_PATH%]

endlocal
goto :eof


:main
setlocal EnableDelayedExpansion

set "ARG1=%~1"

if "%ARG1%" == "-h"        (call :print_help_prompt & endlocal & goto :eof)
if "%ARG1%" == "--help"    (call :print_help_prompt & endlocal & goto :eof)
if "%ARG1%" == "-v"        (echo Version: %VERSION% & endlocal & goto :eof)
if "%ARG1%" == "--version" (echo Version: %VERSION% & endlocal & goto :eof)
if not "%ARG1%" == ""      (call :print_help_prompt & endlocal & goto :eof)

call :check_if_ollama_installed || (endlocal & exit /b !errorlevel!)
call :check_if_open_code_installed || (endlocal & exit /b !errorlevel!)

rem Launching the Ollama desktop application instead of 'ollama serve' command as the desktop
rem app starts and manages the Ollama server in the background, with an icon in the system tray,
rem while 'ollama serve' is a blocking command.
echo [INFO] Launching Ollama: PATH=[%OLLAMA_APP_EXE_PATH%]
start "" "%OLLAMA_APP_EXE_PATH%"

echo [INFO] Launching Open Code: PATH=[%OPEN_CODE_EXE_PATH%]
start "" "%OPEN_CODE_EXE_PATH%"

endlocal
goto :eof

:end
if errorlevel 1 pause
exit /b