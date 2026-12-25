# Graba en video la ventana del juego (debug), sin sonido y sin tocar teclado ni raton: PrintWindow a 30 fotogramas por segundo hacia ffmpeg.
# El sonido lo pone despues mezclar.py con lo que apunta el juego (-recsound). Cierra solo el proceso que abrio.
#   grabar.ps1 -Name clip -ArgLine "-overworld world1 -event w1" -From 6 -Seconds 20 -Out <carpeta>
param([string]$Name, [string]$ArgLine, [double]$From = 0, [double]$Seconds = 20, [string]$Out, [string]$Ffmpeg = $env:FNF_FFMPEG)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing @"
using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
public class GameRecorder {
	[StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
	[DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h, out RECT r);
	[DllImport("user32.dll")] static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
	[DllImport("user32.dll")] static extern bool SetProcessDPIAware();
	[DllImport("winmm.dll")] static extern uint timeBeginPeriod(uint ms);
	static double Epoch() { return (DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalMilliseconds; }
	// Devuelve "epoca del primer fotograma | fotogramas | repetidos"
	public static string Run(Process game, Stream sink, int width, int height, double seconds) {
		SetProcessDPIAware(); timeBeginPeriod(1);
		int total = (int)(seconds * 30), repeated = 0, done = 0;
		byte[] line = new byte[width * height * 4];
		using (Bitmap bmp = new Bitmap(width, height, PixelFormat.Format32bppRgb))
		using (Graphics g = Graphics.FromImage(bmp)) {
			Stopwatch clock = Stopwatch.StartNew(); double begin = Epoch();
			while (done < total && !game.HasExited) {
				double due = done * 1000.0 / 30;
				while (clock.Elapsed.TotalMilliseconds < due) Thread.Sleep(1);
				RECT r; GetClientRect(game.MainWindowHandle, out r);
				if (r.R > 0) {
					IntPtr hdc = g.GetHdc(); PrintWindow(game.MainWindowHandle, hdc, 3); g.ReleaseHdc(hdc);
				}
				BitmapData data = bmp.LockBits(new Rectangle(0, 0, width, height), ImageLockMode.ReadOnly, PixelFormat.Format32bppRgb);
				Marshal.Copy(data.Scan0, line, 0, line.Length); bmp.UnlockBits(data);
				// si se ha retrasado, el mismo fotograma cubre los que faltan: el video va siempre a la hora del reloj
				int until = Math.Min(total, Math.Max(done + 1, (int)(clock.Elapsed.TotalMilliseconds * 30 / 1000) + 1));
				repeated += until - done - 1;
				for (; done < until; done++) sink.Write(line, 0, line.Length);
			}
			return begin.ToString("F0", System.Globalization.CultureInfo.InvariantCulture) + " " + done + " " + repeated;
		}
	}
}
"@
$bin = (Resolve-Path "$PSScriptRoot\..\..\export\debug\windows\bin").Path
New-Item -ItemType Directory -Force $Out | Out-Null
$log = "$Out\$Name.sonidos.txt"
$words = @($ArgLine -split ' ' | Where-Object { $_ }) + @('-mute', '-recsound', $log)
$p = Start-Process -FilePath "$bin\FNF2026Playground.exe" -ArgumentList $words -WorkingDirectory $bin -PassThru -RedirectStandardOutput "$Out\$Name.salida.txt"
$start = Get-Date
while (((Get-Date) - $start).TotalSeconds -lt $From -and -not $p.HasExited) { Start-Sleep -Milliseconds 20 }
$p.Refresh()
$info = New-Object System.Diagnostics.ProcessStartInfo
$info.FileName = $Ffmpeg
$info.Arguments = "-hide_banner -loglevel error -y -f rawvideo -pix_fmt bgr0 -s 1280x720 -r 30 -i - -c:v libx264 -preset veryfast -crf 17 -pix_fmt yuv420p `"$Out\$Name.mudo.mp4`""
$info.UseShellExecute = $false; $info.RedirectStandardInput = $true; $info.CreateNoWindow = $true
$ff = [System.Diagnostics.Process]::Start($info)
$result = [GameRecorder]::Run($p, $ff.StandardInput.BaseStream, 1280, 720, $Seconds)
$ff.StandardInput.Close(); $ff.WaitForExit()
if (-not $p.HasExited) { Stop-Process -Id $p.Id -Confirm:$false }
$result | Out-File -Encoding ascii "$Out\$Name.hora.txt"
"$Name $result"
