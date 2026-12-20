@echo off
REM Plays one castle danmaku level without touching your save. Optional argument: the level id
REM (today, only castle1: Daiyousei). Default: castle1.

set "BOSS=%~1"
if "%BOSS%"=="" set "BOSS=castle1"
call "%~dp0..\play.bat" -danmaku %BOSS%
