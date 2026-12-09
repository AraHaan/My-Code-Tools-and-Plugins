@echo off
if /I "%~1"=="--run" goto :RunNow
cmd /k ""%~f0" --run %*"
exit /b

:RunNow
shift /1
setlocal EnableExtensions

set "toolPath=%~dp0ffmpeg.exe"

set /a converted=0
set /a skipped=0

if exist "%toolPath%" goto :ToolOk
echo Error: ffmpeg.exe not found next to this script.
echo Expected at: "%toolPath%"
goto :Done

:ToolOk

set "quality=32"
set /p "qualityInput=Enter WebM quality (0-63) (lower=better) (default (press Enter for it): 32): "
if not "%qualityInput%"=="" set "quality=%qualityInput%"
call :ValidateQuality
if errorlevel 1 goto :Done

if not "%~1"=="" goto :ArgLoop
call :ProcessFolder "%cd%"
goto :Done

:ArgLoop
if "%~1"=="" goto :Done
call :HandleArg "%~1"
shift /1
goto :ArgLoop

:HandleArg
call :PathExists "%~1"
if not errorlevel 1 goto :ArgExists
echo Skipping missing path: "%~1"
set /a skipped+=1
exit /b

:ArgExists
call :PathIsFolder "%~1"
if not errorlevel 1 goto :ArgIsFolder
if /I "%~x1"==".mp4" goto :ArgIsMP4
echo Skipping non-MP4 file: "%~1"
set /a skipped+=1
exit /b

:ArgIsFolder
call :ProcessFolder "%~f1"
exit /b

:ArgIsMP4
call :IsPartial "%~1"
if not errorlevel 1 exit /b
call :ProcessFile "%~f1"
exit /b

:Done
echo Summary: Converted=%converted% Skipped=%skipped%
exit /b

:ProcessFolder
for /r "%~1" %%n in (*) do call :HandleFolderFile "%%~fn"
exit /b

:HandleFolderFile
if /I "%~x1"==".mp4" goto :FolderIsMP4
echo Skipping non-MP4 file: "%~f1"
set /a skipped+=1
exit /b

:FolderIsMP4
call :IsPartial "%~1"
if not errorlevel 1 exit /b
call :ProcessFile "%~f1"
exit /b

:ProcessFile
echo "%~dpn1.webm"
set "outFile=%~dpn1.webm"
set "partFile=%~dpn1.partial.webm"
"%toolPath%" -hide_banner -nostdin -y -i "%~1" -map 0:v:0 -map "0:a?" -c:v libvpx-vp9 -crf %quality% -b:v 0 -cpu-used 2 -row-mt 1 -deadline good -pix_fmt yuv420p -c:a libopus -b:a 128k "%partFile%" && goto :Encoded
if exist "%partFile%" goto :ConvertFail
"%toolPath%" -hide_banner -nostdin -y -i "\\?\%~f1" -map 0:v:0 -map "0:a?" -c:v libvpx-vp9 -crf %quality% -b:v 0 -cpu-used 2 -row-mt 1 -deadline good -pix_fmt yuv420p -c:a libopus -b:a 128k "\\?\%partFile%" && goto :Encoded
goto :ConvertFail
:Encoded
if not exist "%partFile%" if not exist "\\?\%partFile%" goto :ConvertFail
move /y "%partFile%" "%outFile%" >nul 2>&1 || move /y "\\?\%partFile%" "\\?\%outFile%" >nul 2>&1 || goto :ConvertFail
if not exist "%outFile%" if not exist "\\?\%outFile%" goto :ConvertFail
del /f "%~1" >nul 2>&1 || del /f "\\?\%~f1" >nul 2>&1
set /a converted+=1
exit /b

:IsPartial
set "leaf=%~n1"
if /I "%leaf:~-8%"==".partial" exit /b 0
exit /b 1

:ConvertFail
if exist "%partFile%" del /f "%partFile%" >nul 2>&1
if exist "\\?\%partFile%" del /f "\\?\%partFile%" >nul 2>&1
echo Failed to convert: "%~1"
exit /b

:ValidateQuality
if "%quality%"=="" goto :QualityInvalid
set "qualityProbe=%quality%"
:ProbeDigit
if "%qualityProbe%"=="" goto :ProbeDone
set "one=%qualityProbe:~0,1%"
if "%one%"=="0" goto :ProbeNext
if "%one%"=="1" goto :ProbeNext
if "%one%"=="2" goto :ProbeNext
if "%one%"=="3" goto :ProbeNext
if "%one%"=="4" goto :ProbeNext
if "%one%"=="5" goto :ProbeNext
if "%one%"=="6" goto :ProbeNext
if "%one%"=="7" goto :ProbeNext
if "%one%"=="8" goto :ProbeNext
if "%one%"=="9" goto :ProbeNext
goto :QualityInvalid
:ProbeNext
set "qualityProbe=%qualityProbe:~1%"
goto :ProbeDigit
:ProbeDone
if not "%quality:~2%"=="" goto :QualityInvalid
:StripLeadingZero
if "%quality%"=="0" goto :QualityRange
if not "%quality:~0,1%"=="0" goto :QualityRange
set "quality=%quality:~1%"
goto :StripLeadingZero
:QualityRange
set /a quality=%quality% >nul
if %quality% GTR 63 goto :QualityInvalid
exit /b 0

:QualityInvalid
echo WebM quality must be a whole number from 0 to 63.
exit /b 1

:PathExists
if exist "%~1" exit /b 0
if exist "\\?\%~f1" exit /b 0
exit /b 1

:PathIsFolder
if exist "%~1\*" exit /b 0
if exist "\\?\%~f1\*" exit /b 0
exit /b 1
