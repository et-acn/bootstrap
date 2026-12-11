@echo off
setlocal EnableExtensions DisableDelayedExpansion

if not defined USERPROFILE (
    echo USERPROFILE is not set.
    exit /b 1
)

set "HOME_EMACS=%USERPROFILE%\.emacs.d"
set "APPDATA_PARENT=%USERPROFILE%\appdata\roaming"
set "APPDATA_EMACS=%APPDATA_PARENT%\.emacs.d"
set "TARGET=%USERPROFILE%\-\dotfiles\emacs\.emacs.d"

if not exist "%TARGET%\" (
    echo Target directory does not exist: "%TARGET%"
    exit /b 1
)

call :inspect "%HOME_EMACS%"
set "HOME_STATE=%STATE%"
call :inspect "%APPDATA_EMACS%"
set "APP_STATE=%STATE%"

if "%HOME_STATE%"=="OTHER" (
    echo Home .emacs.d is a reparse point, but not a junction. Refusing to change it.
    exit /b 1
)
if "%APP_STATE%"=="OTHER" (
    echo AppData .emacs.d is a reparse point, but not a junction. Refusing to change it.
    exit /b 1
)

rem Prepare a unique backup name before changing anything.
if "%APP_STATE%"=="NORMAL" (
    set "TS=%DATE%_%TIME%"
    set "TS=%TS:/=%"
    set "TS=%TS:\=%"
    set "TS=%TS::=%"
    set "TS=%TS:.=%"
    set "TS=%TS:,=%"
    set "TS=%TS: =_%"
    set "BACKUP=%APPDATA_PARENT%\auto.emacs.d-%TS%-%RANDOM%"
    if exist "%BACKUP%" (
        echo Backup path already exists; refusing to overwrite it: "%BACKUP%"
        exit /b 1
    )
)

if not exist "%APPDATA_PARENT%\" mkdir "%APPDATA_PARENT%"
if errorlevel 1 (
    echo Could not create AppData directory: "%APPDATA_PARENT%"
    exit /b 1
)

rem Keep a normal home folder; replace only a junction.
if "%HOME_STATE%"=="JUNCTION" (
    rmdir "%HOME_EMACS%"
    if errorlevel 1 (
        echo Could not remove home junction: "%HOME_EMACS%"
        exit /b 1
    )
    mklink /J "%HOME_EMACS%" "%TARGET%"
    if errorlevel 1 (
        echo Could not create home junction.
        exit /b 1
    )
) else if "%HOME_STATE%"=="ABSENT" (
    mklink /J "%HOME_EMACS%" "%TARGET%"
    if errorlevel 1 (
        echo Could not create home junction.
        exit /b 1
    )
)

rem Back up an ordinary AppData folder; remove only an existing junction.
if "%APP_STATE%"=="NORMAL" (
    move "%APPDATA_EMACS%" "%BACKUP%" >nul
    if errorlevel 1 (
        echo Could not back up AppData folder.
        exit /b 1
    )
    echo Backed up AppData folder to: "%BACKUP%"
) else if "%APP_STATE%"=="JUNCTION" (
    rmdir "%APPDATA_EMACS%"
    if errorlevel 1 (
        echo Could not remove AppData junction.
        exit /b 1
    )
)

mklink /J "%APPDATA_EMACS%" "%HOME_EMACS%"
if errorlevel 1 (
    echo Could not create AppData junction.
    exit /b 1
)

echo Setup complete.
exit /b 0

:inspect
set "STATE=ABSENT"
if not exist "%~1" exit /b 0

set "STATE=NORMAL"
dir /a:l /b "%~dp1" 2>nul | findstr /i /x /c:"%~nx1" >nul
if errorlevel 1 exit /b 0

set "STATE=OTHER"
fsutil reparsepoint query "%~1" 2>nul | findstr /i /c:"0xa0000003" >nul
if not errorlevel 1 set "STATE=JUNCTION"
exit /b 0
