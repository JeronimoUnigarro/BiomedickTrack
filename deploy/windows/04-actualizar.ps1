# Actualiza BiomedicTrack con la ultima version de GitHub (rama main).
# Hace respaldo de la base de datos ANTES de tocar nada.
# Uso (PowerShell como Administrador):  .\04-actualizar.ps1
#
# Importante: no edites codigo directamente en el servidor; los cambios se hacen en tu PC,
# se suben a GitHub y aqui solo se actualiza. (El .env y los respaldos NO se tocan.)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\config.ps1"
Assert-Admin
Update-PathFromRegistry

Write-Step 'Respaldo de la base de datos antes de actualizar'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot '05-respaldo.ps1')
if ($LASTEXITCODE -ne 0) { throw 'El respaldo fallo; no se actualiza.' }

Write-Step 'Descargando la ultima version'
Push-Location $BT.App
try {
    $before = (& git rev-parse --short HEAD).Trim()
    Invoke-Native 'git fetch' { & git fetch origin $BT.Branch --quiet }
    Invoke-Native 'git reset' { & git reset --hard "origin/$($BT.Branch)" --quiet }
    $after = (& git rev-parse --short HEAD).Trim()
} finally { Pop-Location }
if ($before -eq $after) { Write-Ok "Ya estaba en la ultima version ($after); se reinstala igual" }
else { Write-Ok "Version $before -> $after" }

# El script se vuelve a cargar por si cambio con la actualizacion
. "$PSScriptRoot\config.ps1"

Write-Step 'Backend'
Install-BackendDeps
Test-BackendConfig
Invoke-Migrations
Write-Ok 'Dependencias y base de datos al dia'

Write-Step 'Frontend'
Publish-Frontend
Write-Ok 'Frontend compilado'

Write-Step 'Reiniciando el backend'
Restart-Service $BT.ServiceName
if (Wait-Backend 40) { Write-Ok 'Backend en linea' }
else { Write-Fail "El backend no responde. Revisa $($BT.Logs)\backend.log"; exit 1 }

Write-Host "`nActualizacion terminada ($after)." -ForegroundColor Green
