@echo off
setlocal

if "%1"=="" goto help
if "%1"=="html" goto html
if "%1"=="html-ar" goto html-ar
if "%1"=="gettext" goto gettext
if "%1"=="update-ar" goto update-ar
if "%1"=="clean" goto clean
if "%1"=="all" goto all
goto help

:html
python -m sphinx -b html source build\html
echo.
echo English docs: build\html\index.html
goto end

:html-ar
set SPHINX_LANG=ar
python -m sphinx -b html -D language=ar source build\html\ar
echo.
echo Arabic docs: build\html\ar\index.html
goto end

:gettext
python -m sphinx -b gettext source build\gettext
goto end

:update-ar
call :gettext
python -m sphinx_intl update -p build\gettext -l ar
echo.
echo Arabic .po files updated. Edit source\locale\ar\LC_MESSAGES\*.po to translate.
goto end

:clean
rmdir /s /q build 2>nul
echo Cleaned.
goto end

:all
call :clean
call :html
call :html-ar
goto end

:help
echo Usage: build-docs.bat [html^|html-ar^|gettext^|update-ar^|clean^|all]
goto end

:end
endlocal
