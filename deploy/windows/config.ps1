# Configuracion compartida por todos los scripts de despliegue.
# Todo BiomedicTrack vive en una sola carpeta independiente: C:\BiomedicTrack

$BT = @{
    Root        = 'C:\BiomedicTrack'
    App         = 'C:\BiomedicTrack\app'          # codigo (git clone del repositorio)
    Config      = 'C:\BiomedicTrack\config'       # web.config generado para IIS
    Logs        = 'C:\BiomedicTrack\logs'         # logs del backend
    Backups     = 'C:\BiomedicTrack\backups'      # respaldos diarios de la base de datos
    RepoUrl     = 'https://github.com/JeronimoUnigarro/BiomedickTrack.git'
    Branch      = 'main'
    ServiceName = 'BiomedicTrackAPI'              # servicio de Windows del backend
    ApiPort     = 8000                            # solo escucha en 127.0.0.1 (no se abre al exterior)
    SiteName    = 'BiomedicTrack'                 # sitio de IIS
    DbName      = 'biomedictrack'
    DbUser      = 'biomedic'
    BackupDays  = 30                              # dias que se guardan los respaldos
}
$BT.Backend  = Join-Path $BT.App 'backend'
$BT.Frontend = Join-Path $BT.App 'frontend'
$BT.Dist     = Join-Path $BT.Frontend 'dist'
$BT.EnvFile  = Join-Path $BT.Backend '.env'
$BT.VenvPy   = Join-Path $BT.Backend '.venv\Scripts\python.exe'

function Write-Step([string]$Text) { Write-Host "`n==> $Text" -ForegroundColor Cyan }
function Write-Ok([string]$Text)   { Write-Host "    [OK] $Text" -ForegroundColor Green }
function Write-Warn([string]$Text) { Write-Host "    [!]  $Text" -ForegroundColor Yellow }
function Write-Fail([string]$Text) { Write-Host "    [X]  $Text" -ForegroundColor Red }

function Assert-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p = New-Object Security.Principal.WindowsPrincipal($id)
    if (-not $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Abre PowerShell como Administrador (clic derecho > Ejecutar como administrador).'
    }
}

function Update-PathFromRegistry {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

function Find-MySqlBin {
    # Se prefiere la carpeta del servidor (MySQL Workbench trae su propio mysql.exe y no sirve)
    $patterns = @('C:\Program Files\MySQL\MySQL Server*\bin', 'C:\Program Files\MariaDB*\bin')
    foreach ($pattern in $patterns) {
        $bin = Get-Item -Path $pattern -ErrorAction SilentlyContinue |
            Where-Object { Test-Path (Join-Path $_.FullName 'mysqldump.exe') } |
            Sort-Object FullName -Descending | Select-Object -First 1
        if ($bin) { return $bin.FullName }
    }
    $cmd = Get-Command mysql.exe -ErrorAction SilentlyContinue
    if ($cmd) { return Split-Path $cmd.Source }
    return $null
}

function Find-Exe([string]$Name) {
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

# Lee DATABASE_URL del .env y devuelve usuario, clave, host, puerto y base
function Get-DbFromEnv {
    if (-not (Test-Path $BT.EnvFile)) { throw "No existe $($BT.EnvFile)" }
    $line = Get-Content $BT.EnvFile | Where-Object { $_ -match '^\s*DATABASE_URL\s*=' } | Select-Object -First 1
    if ($line -notmatch '://([^:]+):([^@]*)@([^:/]+)(?::(\d+))?/([A-Za-z0-9_]+)') {
        throw 'DATABASE_URL no tiene el formato mysql+pymysql://usuario:clave@host:puerto/base'
    }
    $port = '3306'
    if ($Matches[4]) { $port = $Matches[4] }
    return @{
        User = [Uri]::UnescapeDataString($Matches[1])
        Pass = [Uri]::UnescapeDataString($Matches[2])
        Host = $Matches[3]
        Port = $port
        Name = $Matches[5]
    }
}

# Archivo temporal de credenciales para mysql/mysqldump (evita poner la clave en la linea de comandos)
function New-MySqlDefaultsFile([string]$User, [string]$Pass, [string]$DbHost = '127.0.0.1', [string]$Port = '3306') {
    $file = Join-Path $env:TEMP ("bt-my-" + [guid]::NewGuid().ToString('N') + '.cnf')
    $escaped = $Pass.Replace('\', '\\').Replace('"', '\"')
    $content = "[client]`r`nuser=$User`r`npassword=`"$escaped`"`r`nhost=$DbHost`r`nport=$Port`r`n"
    [IO.File]::WriteAllText($file, $content, (New-Object Text.UTF8Encoding($false)))
    return $file
}

function New-RandomSecret([int]$Length = 32) {
    $chars = 'abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'.ToCharArray()
    $bytes = New-Object byte[] $Length
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    return -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })
}

function Invoke-Native([string]$What, [scriptblock]$Block) {
    & $Block
    if ($LASTEXITCODE -ne 0) { throw "$What fallo (codigo $LASTEXITCODE)" }
}

# ------------------------------------------------------------------ pasos compartidos (instalar / actualizar)

function Install-BackendDeps {
    Push-Location $BT.Backend
    try {
        if (-not (Test-Path $BT.VenvPy)) {
            $py = Find-Exe 'python'
            if (-not $py -and (Test-Path 'C:\Python313\python.exe')) { $py = 'C:\Python313\python.exe' }
            if (-not $py) { throw 'No se encontro Python. Ejecuta primero 02-requisitos.ps1' }
            Invoke-Native 'Crear entorno virtual' { & $py -m venv .venv }
        }
        Invoke-Native 'Actualizar pip' { & $BT.VenvPy -m pip install --upgrade pip --quiet --disable-pip-version-check }
        Invoke-Native 'Instalar dependencias del backend' { & $BT.VenvPy -m pip install -r requirements.txt --quiet --disable-pip-version-check }
    } finally { Pop-Location }
}

function Test-BackendConfig {
    Push-Location $BT.Backend
    try {
        Invoke-Native 'Validar configuracion (.env)' {
            & $BT.VenvPy -c "from app.core.config import settings; print('    entorno:', settings.environment, '| docs:', settings.docs_enabled)"
        }
    } finally { Pop-Location }
}

function Invoke-Migrations {
    Push-Location $BT.Backend
    try { Invoke-Native 'Migraciones de base de datos' { & $BT.VenvPy -m alembic upgrade head } }
    finally { Pop-Location }
}

function Publish-Frontend {
    $webConfig = Join-Path $BT.Config 'web.config'
    if (-not (Test-Path $webConfig)) { throw "Falta $webConfig. Ejecuta 03-instalar.ps1" }
    Push-Location $BT.Frontend
    try {
        Invoke-Native 'npm ci' { & npm ci --no-audit --no-fund --loglevel=error }
        $env:VITE_API_URL = '/api'
        Invoke-Native 'Compilar frontend' { & npm run build }
    } finally { Pop-Location; Remove-Item Env:\VITE_API_URL -ErrorAction SilentlyContinue }
    Copy-Item $webConfig (Join-Path $BT.Dist 'web.config') -Force
    & icacls $BT.Dist /grant 'IIS_IUSRS:(OI)(CI)RX' /grant 'IUSR:(OI)(CI)RX' /Q | Out-Null
}

function Get-HttpStatus([string]$Url) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    [Net.ServicePointManager]::ServerCertificateValidationCallback = { $true }
    try {
        $req = [Net.HttpWebRequest]::Create($Url)
        $req.AllowAutoRedirect = $false
        $req.Timeout = 10000
        $resp = $req.GetResponse()
        $code = [int]$resp.StatusCode; $resp.Close(); return $code
    } catch [Net.WebException] {
        if ($_.Exception.Response) { return [int]$_.Exception.Response.StatusCode }
        return 0
    }
}

function Wait-Backend([int]$Seconds = 30) {
    for ($i = 0; $i -lt $Seconds; $i++) {
        if ((Get-HttpStatus "http://127.0.0.1:$($BT.ApiPort)/health") -eq 200) { return $true }
        Start-Sleep -Seconds 1
    }
    return $false
}
