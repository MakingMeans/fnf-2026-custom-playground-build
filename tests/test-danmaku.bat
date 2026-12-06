@echo off
REM Plays one castle danmaku boss without touching your save. Optional argument: the boss id
REM (sentinel, metronome, turntable, crystal, amp, drum, maestro). Default: sentinel.

set "BOSS=%~1"
if "%BOSS%"=="" set "BOSS=sentinel"
call "%~dp0..\play.bat" -danmaku %BOSS%
