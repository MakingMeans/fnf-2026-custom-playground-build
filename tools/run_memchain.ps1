# Prueba de memoria encadenando canciones (16/12/2026, solo debug).
# Juega en botplay los primeros -Sec segundos de cada cancion, sale como con "Exit to menu" (a Freeplay, al mapa o al
# menu principal) y apunta la memoria del proceso en cada vuelta, antes y despues de una recoleccion completa.
# La partida del usuario no se toca: el juego guarda todo en una partida aparte (zz_memtest) mientras dura la prueba.
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\run_memchain.ps1 -Songs "demise,bite,steamunlocked" -Sec 20 -To freeplay
param(
	[Parameter(Mandatory = $true)][string]$Songs,
	[int]$Sec = 20,
	[ValidateSet('freeplay', 'map', 'menu')][string]$To = 'freeplay',
	[int]$TimeoutSec = 900,
	[string]$Extra = "",
	# con -To map: mundo del que se hace una copia temporal zz_memchain (se borra al acabar)
	[string]$World = "world1"
)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class MemChainWindow { [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
public struct RECT { public int L, T, R, B; } }
"@
# en cada momento apuntado se captura tambien la ventana (PrintWindow) para ver que la pantalla esta bien
$shotDir = Join-Path $env:TEMP "memchain_shots"
New-Item -ItemType Directory -Force $shotDir | Out-Null
Get-ChildItem $shotDir -Filter *.png | Remove-Item -Confirm:$false
$list = $Songs.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' }
$bin = Join-Path $PSScriptRoot "..\export\debug\windows\bin" | Resolve-Path
Remove-Item "$bin\song_memmark.txt", "$bin\song_test.txt", "$bin\song_winshot.txt" -ErrorAction SilentlyContinue

$gameArgs = @("-song", $list[0], "-test", "-mute", "-chainsec", $Sec, "-chainto", $To)
$gameArgs += @("-chain", $(if ($list.Count -gt 1) { ($list[1..($list.Count - 1)] -join ',') } else { '-' }))
if ($Extra -ne "") { $gameArgs += $Extra.Split(" ") }
$zzWorld = $null
if ($To -eq 'map') {
	# el mapa se prueba en una copia temporal del mundo (la partida tampoco se toca: con -mute es una copia en memoria)
	$zzWorld = "$bin\assets\shared\overworlds\zz_memchain.json"
	Copy-Item "$bin\assets\shared\overworlds\$World.json" $zzWorld
	$gameArgs += @("-chainworld", "zz_memchain")
}
$log = Join-Path $env:TEMP "fnf-memchain.log"
$p = Start-Process -FilePath "$bin\FNF2026Playground.exe" -ArgumentList $gameArgs -WorkingDirectory $bin -RedirectStandardOutput $log -PassThru
$start = Get-Date
$rows = @()
$peakWS = 0; $peakPriv = 0; $phaseWS = 0; $phasePriv = 0; $lastMem = Get-Date
while (-not $p.HasExited -and ((Get-Date) - $start).TotalSeconds -lt $TimeoutSec) {
	if (((Get-Date) - $lastMem).TotalMilliseconds -ge 500) {
		$lastMem = Get-Date
		try {
			$p.Refresh()
			if ($p.WorkingSet64 -gt $peakWS) { $peakWS = $p.WorkingSet64 }
			if ($p.PrivateMemorySize64 -gt $peakPriv) { $peakPriv = $p.PrivateMemorySize64 }
			if ($p.WorkingSet64 -gt $phaseWS) { $phaseWS = $p.WorkingSet64 }
			if ($p.PrivateMemorySize64 -gt $phasePriv) { $phasePriv = $p.PrivateMemorySize64 }
		} catch {}
	}
	if (Test-Path "$bin\song_memmark.txt") {
		$name = (Get-Content "$bin\song_memmark.txt" -Raw).Trim()
		$p.Refresh()
		$rows += [pscustomobject]@{ Momento = $name; 'En uso (MB)' = [math]::Round($p.WorkingSet64 / 1MB); 'Privada (MB)' = [math]::Round($p.PrivateMemorySize64 / 1MB);
			'Pico del tramo en uso' = [math]::Round($phaseWS / 1MB); 'Pico del tramo privada' = [math]::Round($phasePriv / 1MB) }
		$h = $p.MainWindowHandle
		$r = New-Object MemChainWindow+RECT; [MemChainWindow]::GetWindowRect($h, [ref]$r) | Out-Null
		if (($r.R - $r.L) -gt 0) {
			$b = New-Object System.Drawing.Bitmap ($r.R - $r.L), ($r.B - $r.T); $g = [System.Drawing.Graphics]::FromImage($b); $hdc = $g.GetHdc()
			[MemChainWindow]::PrintWindow($h, $hdc, 2) | Out-Null; $g.ReleaseHdc($hdc); $b.Save("$shotDir\$($name -replace '[^\w-]', '_').png")
		}
		$phaseWS = 0; $phasePriv = 0
		Remove-Item "$bin\song_memmark.txt" -Confirm:$false
	}
	Start-Sleep -Milliseconds 100
}
if (-not $p.HasExited) { Stop-Process -Id $p.Id -Confirm:$false; "TIMEOUT tras $TimeoutSec s" }
if ($zzWorld -ne $null) { Start-Sleep -Milliseconds 500; Remove-Item $zzWorld -Confirm:$false -ErrorAction SilentlyContinue }
"== memoria del proceso en cada momento (desde fuera)"
$rows | Format-Table -AutoSize | Out-String -Width 200
"== pico de toda la prueba: {0:N0} MB en uso, {1:N0} MB privados" -f ($peakWS / 1MB), ($peakPriv / 1MB)
"== registro del juego"
Get-Content "$bin\song_test.txt" -ErrorAction SilentlyContinue
"== capturas: $shotDir"
"== errores en consola"
Select-String -Path $log -Pattern "Critical|Exception|Null Object|\[lua\].*error" | Select-Object -First 20 | ForEach-Object { $_.Line }
