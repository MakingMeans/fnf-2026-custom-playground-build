@echo off
rem Busca y baja (solo imagen, 720p) los videos originales del pack Vocaloid a D:\fnf-mods\vocaloid-hq
rem (docs/VIDEOS_VOCALOID_HQ.md). Se puede repetir: lo ya bajado no se vuelve a bajar.
cd /d "%~dp0.."
python tools\vocaloid_hq.py buscar
python tools\vocaloid_hq.py descargar
pause
