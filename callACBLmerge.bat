@Echo Off
Setlocal Enabledelayedexpansion
Set "UploadFileList="

REM -- find 4-digit year & 2-digit month in order to find the remote dir to search, 
REM -- viz., scores/%year%/%month%
for /f "tokens=1,2,3,4 delims=/ " %%a in ("%date%") do (
	set wday=%%a
	set month=%%b
	set day=%%c
	set year=%%d
)
for /f "tokens=1,2 delims= " %%a in ('date/T') do set today=%%b
:: echo.Today is %today%

REM -- retain only the last 2 chars from the year
set "basename=%year:~2,2%%month%%day%"

:: create MorningAfternoonEveningLate variable 'MAEL'
set MAEL=N
if EXIST \acblscor\gamefile\%basename%.ACM set MAEL=M
if EXIST \acblscor\gamefile\%basename%.ACA set MAEL=A
if EXIST \acblscor\gamefile\%basename%.ACE set MAEL=E
if EXIST \acblscor\gamefile\%basename%.ACL set MAEL=L

:: create "UploadFileList", a list of the files to be uploaded to the website
if %MAEL%==N (
	echo.
	echo. No ACBL score file found for today - previous games may be processed.
:: branch to routine which asks director to select the game to create results for
	Goto:EOF
) ELSE (
	echo.	Found ACBL score file  %basename%.AC%MAEL%
	Call Set "gamefname=\acblscor\gamefile\%basename%.AC%MAEL%"
	Call Set "UploadFileList=\acblscor\gamefile\%basename%.AC%MAEL%"
)
:: echo. 
:: echo. Add the txt summary file to the upload file list.
if EXIST \acblscor\gamefile\%basename%%MAEL%.txt (
	echo.	Found game summary %basename%%MAEL%.txt 
	Call Set "resfname=\acblscor\gamefile\%basename%%MAEL%.txt"
	Call Set "UploadFileList=%UploadFileList% \acblscor\gamefile\%basename%%MAEL%.txt"
) ELSE (
	echo.	Warning - the required txt game summary \acblscor\gamefile\%basename%%MAEL%.txt was not found.
	echo.	Warning - Please create the game summary and try again.
	Goto:EOF
)

:: echo. Add the BWS file to the upload file list.
if EXIST \acblscor\gamefile\%basename%%MAEL%.BWS (
	echo.	Found Bridgemate file  %basename%%MAEL%.BWS 
	Call Set "bwsfname=\acblscor\gamefile\%basename%%MAEL%.BWS"
	Call Set "UploadFileList=%UploadFileList% \acblscor\gamefile\%basename%%MAEL%.BWS"
) ELSE (
	echo.	Warning - Bridgemate file %basename%%MAEL%.BWS NOT found. Your score summary will NOT show the contracts.
)

:: echo. Add the pdf file to the upload file list.
if EXIST \acblscor\HRs\%basename%%MAEL%.pdf (
	echo.	Found Hand record file %basename%%MAEL%.pdf
	Call Set "pdffname=%basename%%MAEL%.pdf"
	Call Set "UploadFileList=%UploadFileList% \acblscor\HRs\%basename%%MAEL%.pdf"
) ELSE (
	echo.	Warning - Hand record file %basename%%MAEL%.pdf NOT found. Your hand record sheet will NOT display.
)

:: echo. Add the bri file to the upload file list.
if EXIST \dmpro\%basename%%MAEL%.bri (
	echo.	Found Hand record file %basename%%MAEL%.bri
	Call Set "handfname=\dmpro\%basename%%MAEL%.bri"
	Call Set "UploadFileList=%UploadFileList% \dmpro\%basename%%MAEL%.bri"
) ELSE (
	echo.	Warning - Hand record file %basename%%MAEL%.bri NOT found. Your score summary will NOT show the hands.
)

:RunACBLmerge
echo. 
echo.Running 'ACBLmerge'
echo. 
"C:\Program Files\ACBLmerge\ACBLmerge.pl" -h %handfname% -r %resfname% -b %bwsfname% -o C:\acblscor\gamefile\%basename%%MAEL%.htm -pdf %pdffname% -dd -w -tm -as -iphone -fs -mp

echo.Verifying ACBLmerge operation
:: make a list of files created today, so they may be uploaded via ftp mput
cd \acblscor\gamefile
For /F "tokens=1,2,3,4,5 Delims= " %%a In ('"Dir 1*.htm"') Do (
	if /i "%%a"=="%today%" (
		call Set "UploadFileList=%%UploadFileList%% \acblscor\gamefile\%%e"
	)
)

:: tell the director whether any of today's expected output files were NOT found
:: cd \bridgeftp\vhftp
:: set "ExpectedFiles=%basename%R%MAEL%*.htm %basename%%MAEL%_*.js %basename%%MAEL%*.htm %basename%tt*.htm" 
:: echo.ExpectedFiles list %ExpectedFiles%
:: if NOT %MAEL%==N (
:: 	For /F "tokens=*" %%I In ("%ExpectedFiles%") Do Call :PARSE_EXPECTED %%I
:: )
echo.
echo.	Files to be uploaded today: %UploadFileList%
echo.

:: Customize below for your website

:: upload all of today's files via an mput ftp command
echo.cd scores/ > %temp%\mput.ftp
echo.mput %UploadFileList% >> %temp%\mput.ftp
echo.bye >> %temp%\mput.ftp
:: uncomment next 2 lines to review ftp command file
:: echo.contents of ^%temp%\mput.ftp
:: type %temp%\mput.ftp

echo.
echo.Uploading files in a minimized window - it will vanish by itself, please wait
start "Uploading" /D\acblscor /min /wait ftplogin.bat %temp%\mput.ftp
echo.
echo.Congratulations, yer done uploading!
echo.

echo.Yer almost done ... If anything looks odd, tell me about it (Dick)
pause
GoTo:EOF


:PARSE_EXPECTED
If "%1"=="" GoTo :EOF
	If NOT EXIST %1 echo.	Warning: expected file %1 not found
Shift
GoTo :PARSE_EXPECTED

