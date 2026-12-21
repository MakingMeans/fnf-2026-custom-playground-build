# Portadas del Freeplay para las canciones sin arte oficial: juega cada cancion con el bot, sin HUD ni contador de FPS
# (-nohud), captura la ventana (PrintWindow) a los N segundos y cierra el juego (-quitaftershots). Despues,
# tools/freeplay_stage_covers.py convierte las capturas en portadas de 300x300.
#
# Uso:  powershell -File tools\freeplay_stage_shots.ps1 [-Songs "id,id@segundos,..."] [-At 35] [-Out carpeta]
#   Sin -Songs: todas las de data/freeplay.json que no tengan images/freeplay/songs/<id>.png.
#   id@segundos cambia el segundo de la captura de esa cancion (si a los 35 s sale una escena en negro, por ejemplo).
# Respeta el candado .claude/build.lock (espera a que diga "libre" y lo suelta despues de cada cancion). Siempre -mute
# (lo pone run_songtest.ps1) y sin tocar la partida del usuario. Solo debug.
# -NoChars (20/12/2026): dos capturas por cancion, la normal y, 1,5 s despues, sin personajes (el escenario limpio), y en
# winshots_<id>\dadbox.txt donde estaba el rival en pantalla. Las usan las portadas de retrato (RETRATO en freeplay_stage_covers.py).
param([string]$Songs = "", [string]$At = "35", [string]$Out = "$env:TEMP\fnf-stage-shots", [switch]$NoChars)
$repo = Split-Path -Parent $PSScriptRoot
$lock = Join-Path $repo ".claude\build.lock"
if ($Songs -eq "") {
	$Songs = & python -I -c @"
import json, os, sys
repo = sys.argv[1]
d = json.load(open(os.path.join(repo, 'assets/shared/data/freeplay.json'), encoding='utf-8'))
ids = [s for g in d['groups'] for s in g['songs']]
print(','.join(s for s in ids if not os.path.exists(os.path.join(repo, 'assets/shared/images/freeplay/songs', s + '.png'))))
"@ $repo
	if ($Songs -eq "") { "Todas las canciones tienen portada."; exit 0 }
}
foreach ($entry in $Songs.Split(",")) {
	$parts = $entry.Split("@"); $song = $parts[0]; $t = if ($parts.Length -gt 1) { $parts[1] } else { $At }
	if (Test-Path $lock) { while ((Get-Content $lock -Raw).Trim() -notmatch "^libre") { Start-Sleep -Seconds 5 } }
	Set-Content $lock ("stage-shots " + (Get-Date -Format "HH:mm")) -NoNewline
	try {
		$shots = $t; $extra = "-nohud -quitaftershots"
		if ($NoChars) { $shots = "$t," + ([double]$t + 1.5); $extra += " -nochars" }
		& powershell -NoProfile -File (Join-Path $PSScriptRoot "run_songtest.ps1") -Song $song -WinShots $shots -Extra $extra -TimeoutSec 200 -Out $Out |
			Select-String "pico|TIMEOUT|QUITAFTER|DADBOX" | ForEach-Object { "$song :: " + $_.Line }
		if ($NoChars) {
			$box = Select-String -Path (Join-Path $repo "export\debug\windows\bin\song_test.txt") -Pattern "DADBOX" -ErrorAction SilentlyContinue | Select-Object -First 1
			if ($box) { Set-Content (Join-Path $Out "winshots_$song\dadbox.txt") $box.Line -NoNewline }
		}
	} finally { Set-Content $lock "libre" -NoNewline }
	Start-Sleep -Seconds 8  # hueco para que otra linea de trabajo coja el candado
}
"Capturas en $Out. Siguiente paso: python -I tools\freeplay_stage_covers.py --add `"$Out`" (y el encuadre de las nuevas, en su CROPS)"
