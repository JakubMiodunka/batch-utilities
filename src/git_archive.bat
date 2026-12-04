@echo off

rem Defining constants.
set "VERSION=2"
set "TEMPORARY_GIT_DIRECTORY_PATH=.\git-archive-tmp.git"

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
echo     Automation tool for Git repositories archivisation.
echo     Supports cloning repositories as a mirror (.git) and converting them into bundles.
echo.
echo     Due to the 'fail-fast' policy utilized in the script, a temporary directory
echo     may remain at '%TEMPORARY_GIT_DIRECTORY_PATH%' on bundle creation failure
echo     and require manual removal.
echo.
echo CONFIGURATION:
echo     Target repositories and destination paths must be defined
echo     statically within the 'main' routine of this script.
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

:log
setlocal

set "LOGGING_LEVEL=%~1"
set "MESSAGE=%~2"

if "%LOGGING_LEVEL%" == "error" (set "MESSAGE_LABEL=ERROR")
if "%LOGGING_LEVEL%" == "warning" (set "MESSAGE_LABEL=WARNING")
if "%LOGGING_LEVEL%" == "info" (set "MESSAGE_LABEL=INFO")

if "%MESSAGE_LABEL%" EQU "" (
    echo Invalid logging level specified: %LOGGING_LEVEL%
    endlocal
    exit /b 1
)

echo [%MESSAGE_LABEL%] %MESSAGE%

endlocal
goto :eof

:exit_if_git_not_installed
setlocal

call :log info "Checking if GIT client installed:"

git --version
set "GIT_VERSION_EXIT_CODE=%errorlevel%"

if %GIT_VERSION_EXIT_CODE% NEQ 0 (
    call :log error "GIT client not installed: EXIT_CODE=[%GIT_VERSION_EXIT_CODE%]"
    endlocal
    exit /b 2
)

call :log info "GIT client installed:"

endlocal
goto :eof

:prepare_git_directory
setlocal

set "REPOSITORY_URL=%~1"
set "TARGET_DIRECTORY_PATH=%~f2"
set "TARGET_DIRECTORY_SUFFIX=%~x2"

call :log info "Cloning repository: URL=[%REPOSITORY_URL%], TARGET=[%TARGET_DIRECTORY_PATH%]"

if exist "%TARGET_DIRECTORY_PATH%" (
    call :log error "Directory already exists: PATH=[%TARGET_DIRECTORY_PATH%]"
    endlocal
    exit /b 3
)

if not "%TARGET_DIRECTORY_SUFFIX%" == ".git" (
    call :log error "Directory suffix invalid: PATH=[%TARGET_DIRECTORY_PATH%]"
    endlocal
    exit /b 4
)

git clone --mirror "%REPOSITORY_URL%" "%TARGET_DIRECTORY_PATH%"
set "GIT_CLONE_EXIT_CODE=%errorlevel%"

if %GIT_CLONE_EXIT_CODE% NEQ 0 (
    call :log error "Failed to clone repository: URL=[%REPOSITORY_URL%], TARGET=[%TARGET_DIRECTORY_PATH%], EXIT_CODE=[%GIT_CLONE_EXIT_CODE%]"
    endlocal
    exit /b 5
)

call :log info "Repository cloned successfully: URL=[%REPOSITORY_URL%], TARGET=[%TARGET_DIRECTORY_PATH%]"

endlocal
goto :eof

:prepare_bundle_file
setlocal EnableDelayedExpansion

set "REPOSITORY_URL=%~1"
set "TARGET_FILE_PATH=%~f2"
set "TARGET_FILE_EXTENSION=%~x2"

call :log info "Preparing bundle file: URL=[%REPOSITORY_URL%], TARGET=[%TARGET_FILE_PATH%]"
call :log info "Preparing temporary GIT directory: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%]"

if exist "%TEMPORARY_GIT_DIRECTORY_PATH%" (
    call :log warning "Directory already exist: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%]"
    call :log warning "Deleting directory: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%]"
    
    rmdir /s /q "%TEMPORARY_GIT_DIRECTORY_PATH%"
    set "RMDIR_EXIT_CODE=%errorlevel%"

    if !RMDIR_EXIT_CODE! NEQ 0 (
        call :log error "Directory deletion failed: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%], EXIT_CODE=[%RMDIR_EXIT_CODE%]"
        endlocal
        exit /b 6
    )

    call :log warning "Directory deletion successful: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%]"
)

call :prepare_git_directory "%REPOSITORY_URL%" "%TEMPORARY_GIT_DIRECTORY_PATH%"

call :log info "Temporary GIT directory creation successful: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%]"
call :log info "Converting GIT directory to bundle file: SOURCE=[%TEMPORARY_GIT_DIRECTORY_PATH%], TARGET=[%TARGET_FILE_PATH%]"

if exist "%TARGET_FILE_PATH%" (
    call :log error "File already exists: PATH=[%TARGET_FILE_PATH%]"
    endlocal
    exit /b 7
)

if not "%TARGET_FILE_EXTENSION%" == ".bundle" (
    call :log error "File extension invalid: PATH=[%TARGET_FILE_PATH%]"
    endlocal
    exit /b 8
)

git -C "%TEMPORARY_GIT_DIRECTORY_PATH%" bundle create "%TARGET_FILE_PATH%" --all
set "GIT_BUNDLE_EXIT_CODE=%errorlevel%"

if %GIT_BUNDLE_EXIT_CODE% NEQ 0 (
    call :log error "Conversion to bundle file failed: SOURCE=[%TEMPORARY_GIT_DIRECTORY_PATH%], TARGET=[%TARGET_FILE_PATH%], EXIT_CODE=[%GIT_BUNDLE_EXIT_CODE%]"
    endlocal
    exit /b 9
)

call :log info "Conversion to bundle file successful: SOURCE=[%TEMPORARY_GIT_DIRECTORY_PATH%], TARGET=[%TARGET_FILE_PATH%]"
call :log info "Deleting temporary GIT directory: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%]"

rmdir /s /q "%TEMPORARY_GIT_DIRECTORY_PATH%"
set "RMDIR_EXIT_CODE=%errorlevel%"

if %RMDIR_EXIT_CODE% NEQ 0 (
    call :log error "Directory deletion failed: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%], EXIT_CODE=[%RMDIR_EXIT_CODE%]"
    endlocal
    exit /b 10
)

call :log info "Directory deletion successful: PATH=[%TEMPORARY_GIT_DIRECTORY_PATH%]"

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

call :exit_if_git_not_installed || (endlocal & exit /b !errorlevel!)

rem Define repositories to archive and their destinations below:
rem   - Clone as mirror (.git): call :prepare_git_directory "<REPOSITORY_URL>" "<PATH_TO_GIT_DIRECTORY>" || (endlocal & exit /b !errorlevel!)
rem   - Export as bundle (.bundle): call :prepare_bundle_file "<REPOSITORY_URL>" "<PATH_TO_BUNDLE_FILE>" || (endlocal & exit /b !errorlevel!)
rem Examples below:

call :prepare_git_directory "https://github.com/JakubMiodunka/batch-utilities.git" "batch-utilities.git" || (endlocal & exit /b !errorlevel!)
call :prepare_bundle_file "https://github.com/JakubMiodunka/batch-utilities.git" "batch-utilities.bundle" || (endlocal & exit /b !errorlevel!)

endlocal
goto :eof

:end
pause
exit /b
