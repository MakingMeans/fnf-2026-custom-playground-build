<#
.SYNOPSIS
  Descomprime los mods descargados en D:\fnf-mods, cada uno en su propia carpeta con un nombre reconocible.

.DESCRIPTION
  Para cada .zip, .rar o .7z suelto en la carpeta de mods:
    1. elige el nombre de la carpeta con la tabla $Names (de abajo; si no está, lo saca del nombre del archivo sin el
       sufijo de GameBanana, p. ej. "vsvamp_427f3.zip" -> "vsvamp");
    2. lo descomprime con 7-Zip en esa carpeta (si todo venía dentro de una sola carpeta, la sube un nivel);
    3. mueve el archivo comprimido a "_descargas"; con -Delete lo borra (solo si se descomprimió bien y la carpeta
       tiene archivos).
  Si la carpeta ya existe, ese archivo se salta (y con -Delete no se borra).
  Con -RenameOld renombra además las carpetas de los mods que ya estaban (mamami -> marios-madness-v2...; tabla
  $OldNames, la misma que RENAMED en tools/mods_root.py). Solo lo hace cuando tools/mods_root.py ya conoce los nombres
  nuevos: si no, los scripts de tools/ports dejarían de encontrar sus mods, así que avisa y no toca nada.
  El inventario de cada mod (motor, canciones, código publicado) está en docs/MODS_ORIGEN.md.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\unpack_mods.ps1 -DryRun   # solo dice qué haría
  powershell -ExecutionPolicy Bypass -File tools\unpack_mods.ps1           # lo hace
  powershell -ExecutionPolicy Bypass -File tools\unpack_mods.ps1 -RenameOld -Delete   # todo de una vez
#>
param(
    [string]$Root = 'D:\fnf-mods',
    [switch]$DryRun,
    [switch]$RenameOld,
    [switch]$Delete
)
$ErrorActionPreference = 'Stop'

$SevenZip = 'C:\Program Files\7-Zip\7z.exe'
if (-not (Test-Path $SevenZip)) { throw "No encuentro 7-Zip en $SevenZip" }
if (-not (Test-Path $Root)) { throw "No existe la carpeta $Root" }

# patrón del archivo descargado -> nombre de la carpeta (minúsculas y guiones; el primero que encaje)
$Names = [ordered]@{
    '*bad*ending*'               = 'doki-doki-takeover-bad-ending'   # antes que la de Doki Doki Takeover Plus
    'akage_reimagined*'          = 'akage-reimagined'
    'Doki.Doki.Takeover*'        = 'doki-doki-takeover-plus'
    'entity*'                    = 'entity-demo'
    'floweringfnf*'              = 'touhou-funkin'
    'funky_murder_night*'        = 'funky-murder-night'
    'ghost_train*'               = 'ghost-train'
    'mid-fight-masses*'          = 'mid-fight-masses'
    'preview4-hexdesktop*'       = 'hex-v3'
    'qt_psyched-up*'             = 'qt-psyched-up'
    'vocaloid_pack*'             = 'vocaloid-pack'
    'vsvamp*'                    = 'vs-vamp'
    'vs_oeea_cat*'               = 'vs-oeea-cat'
    'x-pansion*'                 = 'whitty-x-pansion'
    'pibby_apocalypse*'          = 'pibby-apocalypse'
    'skeletons_vs_jellybean*'    = 'skeletons-vs-jellybean'         # Atrocity
    'indie_cross_-_crossed_out*' = 'indie-cross-crossed-out'
    'carti dropped*'             = 'hit-single'                     # Hit Single (Silly Billy, Let There Be Light...)
}

# carpetas de los mods que ya estaban -> nombre nuevo (aprobado el 17/12/2026; ver docs/MODS_ORIGEN.md)
$OldNames = [ordered]@{
    'mamami'  = 'marios-madness-v2'
    'sanic'   = 'vs-sonic-exe'
    'field'   = 'gorefield'
    'dustin'  = 'friday-night-dustin'
    'sponge'  = 'bikini-horrors'
    'ourple'  = 'vs-ourple-guy'
    'teto1'   = 'qsych-teto-pack'
    'clubpe'  = 'clubp-literature'
    'hakurei' = 'hakurei-ii'
    'ogmod'   = 'fnf-2024-copy-paste'
}

if ($RenameOld)
{
    $rootPy = Join-Path $PSScriptRoot 'mods_root.py'
    if (-not (Test-Path $rootPy) -or -not (Select-String -Path $rootPy -Pattern 'marios-madness-v2' -Quiet))
    {
        Write-Warning 'tools/mods_root.py aun usa los nombres viejos: renombrar ahora romperia los scripts de tools/ports. No se renombra nada.'
    }
    else
    {
        foreach ($old in $OldNames.Keys)
        {
            $from = Join-Path $Root $old
            $to = Join-Path $Root $OldNames[$old]
            if (-not (Test-Path $from)) { continue }
            if (Test-Path $to) { Write-Host ("SALTO   {0} -> {1} (ya existe)" -f $old, $OldNames[$old]); continue }
            Write-Host ("{0}  {1} -> {2}" -f $(if ($DryRun) { 'HARIA ' } else { 'RENOMB ' }), $old, $OldNames[$old])
            if (-not $DryRun) { Rename-Item $from $OldNames[$old] }
        }
    }
}

$Done = Join-Path $Root '_descargas'
$archives = @(Get-ChildItem $Root -File | Where-Object { $_.Extension -in '.zip', '.rar', '.7z' } | Sort-Object Name)
if ($archives.Count -eq 0) { Write-Host "No hay archivos comprimidos sueltos en $Root"; return }
$free = (Get-PSDrive ($Root.Substring(0, 1))).Free
$need = ($archives | Measure-Object Length -Sum).Sum * 2   # lo descomprimido ocupa mas que el comprimido
if ($free -lt $need) { throw ("Hacen falta unos {0:N0} GB libres y hay {1:N0}" -f ($need / 1GB), ($free / 1GB)) }
if ($DryRun) { Write-Host ("(simulacion: no se descomprime, ni se mueve, ni se borra nada{0})" -f $(if ($Delete) { '; con -Delete se borraria cada comprimido tras descomprimirlo bien' } else { '' })) }

$ok = 0; $skipped = 0; $failed = 0
foreach ($arc in $archives)
{
    $name = $null
    foreach ($pattern in $Names.Keys) { if ($arc.Name -like $pattern) { $name = $Names[$pattern]; break } }
    $guessed = $false
    if (-not $name)
    {
        # sin entrada en la tabla: el nombre del archivo sin el sufijo "_xxxxx" de GameBanana
        $name = (($arc.BaseName.ToLower() -replace '_[0-9a-f]{5}$', '') -replace '[^a-z0-9]+', '-').Trim('-')
        $guessed = $true
    }
    $dest = Join-Path $Root $name
    $sizeMb = [math]::Round($arc.Length / 1MB)
    if (Test-Path $dest)
    {
        Write-Host ("SALTO   {0} -> {1} (esa carpeta ya existe)" -f $arc.Name, $name)
        $skipped++
        continue
    }
    Write-Host ("{0}  {1} ({2} MB) -> {3}{4}" -f $(if ($DryRun) { 'HARIA ' } else { 'DESCOMP' }), $arc.Name, $sizeMb, $name, $(if ($guessed) { '   [nombre sacado del archivo]' } else { '' }))
    if ($DryRun) { $ok++; continue }

    $tmp = Join-Path $Root ('_tmp_' + $name)
    if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
    & $SevenZip x $arc.FullName "-o$tmp" -y | Out-Null
    if ($LASTEXITCODE -ne 0)
    {
        Write-Warning ("7-Zip fallo con {0} (codigo {1}); no se ha movido nada" -f $arc.Name, $LASTEXITCODE)
        if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
        $failed++
        continue
    }
    # si todo venía dentro de una sola carpeta, se sube un nivel para no tener mod\mod\...
    $items = @(Get-ChildItem $tmp -Force)
    if ($items.Count -eq 1 -and $items[0].PSIsContainer)
    {
        Move-Item $items[0].FullName $dest
        Remove-Item $tmp -Force
    }
    else
    {
        Rename-Item $tmp $name
    }
    if ($Delete)
    {
        # solo si la carpeta quedó con archivos dentro
        if (@(Get-ChildItem $dest -Recurse -File -Force | Select-Object -First 1).Count -gt 0)
        {
            Remove-Item $arc.FullName -Force
            Write-Host ("        borrado {0}" -f $arc.Name)
        }
        else
        {
            Write-Warning ("{0} esta vacia: no se borra {1}" -f $name, $arc.Name)
        }
    }
    else
    {
        New-Item -ItemType Directory -Force $Done | Out-Null
        Move-Item $arc.FullName (Join-Path $Done $arc.Name)
    }
    $ok++
}
Write-Host ("Listo: {0} {1}, {2} saltados, {3} con error." -f $ok, $(if ($DryRun) { 'por descomprimir' } else { 'descomprimidos' }), $skipped, $failed)
if (-not $DryRun -and -not $Delete -and $ok -gt 0) { Write-Host "Los comprimidos originales quedan en $Done" }
