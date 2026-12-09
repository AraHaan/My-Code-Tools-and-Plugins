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

set "quality=23"
set /p "qualityInput=Enter MP4 quality (0-51) (lower=better) (default (press Enter for it): 23): "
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
if /I "%~x1"==".webm" goto :ArgIsWEBM
echo Skipping non-WEBM file: "%~1"
set /a skipped+=1
exit /b

:ArgIsFolder
call :ProcessFolder "%~f1"
exit /b

:ArgIsWEBM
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
if /I "%~x1"==".webm" goto :FolderIsWEBM
echo Skipping non-WEBM file: "%~f1"
set /a skipped+=1
exit /b

:FolderIsWEBM
call :IsPartial "%~1"
if not errorlevel 1 exit /b
call :ProcessFile "%~f1"
exit /b

:ProcessFile
echo "%~dpn1.mp4"
set "outFile=%~dpn1.mp4"
set "partFile=%~dpn1.partial.mp4"
"%toolPath%" -hide_banner -nostdin -y -i "%~1" -map 0:v:0 -map "0:a?" -c:v libx264 -preset medium -crf %quality% -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "%partFile%" && goto :Encoded
if exist "%partFile%" goto :ConvertFail
"%toolPath%" -hide_banner -nostdin -y -i "\\?\%~f1" -map 0:v:0 -map "0:a?" -c:v libx264 -preset medium -crf %quality% -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart "\\?\%partFile%" && goto :Encoded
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
if %quality% GTR 51 goto :QualityInvalid
exit /b 0

:QualityInvalid
echo MP4 quality must be a whole number from 0 to 51.
exit /b 1

:PathExists
if exist "%~1" exit /b 0
if exist "\\?\%~f1" exit /b 0
exit /b 1

:PathIsFolder
if exist "%~1\*" exit /b 0
if exist "\\?\%~f1\*" exit /b 0
exit /b 1
