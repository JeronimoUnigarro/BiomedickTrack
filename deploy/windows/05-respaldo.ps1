# Respaldo de la base de datos en C:\BiomedicTrack\backups (archivo .zip con un .sql dentro).
# Se ejecuta solo cada dia a las 2:00 a. m. (tarea programada) y antes de cada actualizacion.
# Uso manual (PowerShell como Administrador):  .\05-respaldo.ps1
#
# Restaurar un respaldo (CUIDADO: reemplaza los datos actuales):
#   1. Descomprimir el .zip  ->  biomedictrack_AAAA-MM-DD_HHMM.sql
#   2. mysql -u root -p < biomedictrack_AAAA-MM-DD_HHMM.sql
#   (o en HeidiSQL: Archivo > Ejecutar archivo SQL)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\config.ps1"

$mysqlBin = Find-MySqlBin
if (-not $mysqlBin) { throw 'No se encontro MySQL' }
New-Item -ItemType Directory -Force -Path $BT.Backups, $BT.Logs | Out-Null

$db = Get-DbFromEnv
$stamp = Get-Date -Format 'yyyy-MM-dd_HHmm'
$sqlFile = Join-Path $BT.Backups "$($db.Name)_$stamp.sql"
$zipFile = "$sqlFile.zip"
$cnf = New-MySqlDefaultsFile $db.User $db.Pass $db.Host $db.Port
try {
    & (Join-Path $mysqlBin 'mysqldump.exe') "--defaults-extra-file=$cnf" --single-transaction --no-tablespaces `
        --routines --triggers --default-character-set=utf8mb4 "--result-file=$sqlFile" --databases $db.Name
    if ($LASTEXITCODE -ne 0) { throw "mysqldump fallo (codigo $LASTEXITCODE)" }
} finally { Remove-Item $cnf -Force -ErrorAction SilentlyContinue }

Compress-Archive -Path $sqlFile -DestinationPath $zipFile -Force
Remove-Item $sqlFile -Force

$limit = (Get-Date).AddDays(-$BT.BackupDays)
Get-ChildItem $BT.Backups -Filter '*.sql.zip' | Where-Object { $_.LastWriteTime -lt $limit } | Remove-Item -Force

$size = '{0:N1} MB' -f ((Get-Item $zipFile).Length / 1MB)
Write-Host "Respaldo creado: $zipFile ($size)" -ForegroundColor Green
"$(Get-Date -Format s) OK $zipFile $size" | Add-Content (Join-Path $BT.Logs 'respaldos.log')
