# tools/run_releaseshots.ps1 (18/12/2026): abre la RELEASE en una cancion, en botplay y en silencio (-mute: la partida es
# una copia, TestSave.isolate), y captura la ventana con PrintWindow cada -Every segundos de reloj entre -From y -To (el
# contador de FPS sale en la captura si esta puesto en las opciones). Luego cierra el proceso que abrio.
# Para comprobar en la release un tramo que el probador (solo debug, sin optimizar) da por lento:
#   powershell -ExecutionPolicy Bypass -File tools\run_releaseshots.ps1 -Song suffering-siblings-v3 -From 60 -To 440 -Every 20
param(
	[Parameter(Mandatory = $true)][string]$Song,
	[int]$From = 0,
	[int]$To = 60,
	[int]$Every = 10,
	[string]$Out = "$env:TEMP\fnf-songtest\release_$Song"
)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class RelShot {
	[StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
	[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
}
"@
$bin = Join-Path $PSScriptRoot "..\export\release\windows\bin" | Resolve-Path
New-Item -ItemType Directory -Force $Out | Out-Null
Get-ChildItem $Out -Filter *.png | Remove-Item -Confirm:$false
$p = Start-Process -FilePath "$bin\FNF2026Playground.exe" -ArgumentList @("-song", $Song, "-botplay", "-mute") -WorkingDirectory $bin -PassThru
$start = Get-Date
$next = $From
while (-not $p.HasExited -and $next -le $To) {
	$t = ((Get-Date) - $start).TotalSeconds
	if ($t -ge $next) {
		$p.Refresh(); $h = $p.MainWindowHandle
		$r = New-Object RelShot+RECT; [RelShot]::GetWindowRect($h, [ref]$r) | Out-Null
		if (($r.R - $r.L) -gt 0) {
			$b = New-Object System.Drawing.Bitmap ($r.R - $r.L), ($r.B - $r.T); $g = [System.Drawing.Graphics]::FromImage($b); $hdc = $g.GetHdc()
			[RelShot]::PrintWindow($h, $hdc, 2) | Out-Null; $g.ReleaseHdc($hdc); $b.Save(("$Out\reloj-{0:D3}.png" -f $next))
		}
		$next += $Every
	}
	Start-Sleep -Milliseconds 200
}
if (-not $p.HasExited) { Stop-Process -Id $p.Id -Confirm:$false }
Get-ChildItem $Out -Filter *.png -Name
