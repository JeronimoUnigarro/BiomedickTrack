cuanok# Paso 3: instala BiomedicTrack en C:\BiomedicTrack y lo deja corriendo.
# Se puede volver a ejecutar sin problema (no borra datos ni el .env existente).
#
# Uso (PowerShell como Administrador, desde C:\BiomedicTrack\app\deploy\windows):
#   .\03-instalar.ps1 -Direccion 10.20.30.40
#   .\03-instalar.ps1 -Direccion biomedictrack.hospital.com -CertThumbprint <huella del certificado de TI>
#
#   -Direccion       IP o dominio con el que se abrira la app (obligatorio)
#   -CertThumbprint  certificado HTTPS entregado por TI (si no se da, se crea uno autofirmado)
#   -SinHttps        solo HTTP (NO recomendado: la camara para escanear QR no funciona sin HTTPS)
#   -HttpPort / -HttpsPort  si TI pide otros puertos (por defecto 80 y 443)
#   -RegenerarEnv    vuelve a crear backend\.env (se pierde la configuracion anterior)

param(
    [Parameter(Mandatory = $true)][string]$Direccion,
    [string]$CertThumbprint,
    [switch]$SinHttps,
    [int]$HttpPort = 80,
    [int]$HttpsPort = 443,
    [switch]$RegenerarEnv
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\config.ps1"
Assert-Admin
Update-PathFromRegistry

$Direccion = $Direccion.Trim().TrimEnd('/') -replace '^https?://', ''
$scheme = if ($SinHttps) { 'http' } else { 'https' }
$port = if ($SinHttps) { $HttpPort } else { $HttpsPort }
$PublicUrl = "${scheme}://$Direccion"
if (($SinHttps -and $HttpPort -ne 80) -or (-not $SinHttps -and $HttpsPort -ne 443)) { $PublicUrl = "${PublicUrl}:$port" }

# ================================================================ 1. Verificaciones
Write-Step 'Verificando requisitos'
if (-not (Test-Path (Join-Path $BT.App '.git'))) { throw "No existe el codigo en $($BT.App). Haz primero el git clone (GUIA.md, paso 4)." }
foreach ($tool in 'python', 'npm', 'nssm', 'git') {
    if (-not (Find-Exe $tool) -and -not ($tool -eq 'python' -and (Test-Path 'C:\Python313\python.exe'))) {
        throw "Falta '$tool'. Ejecuta 02-requisitos.ps1 y abre una nueva ventana de PowerShell."
    }
}
$mysqlBin = Find-MySqlBin
if (-not $mysqlBin) { throw 'MySQL no esta instalado (GUIA.md, paso 5).' }
if (-not (Test-Path "$env:windir\System32\inetsrv\rewrite.dll")) { throw 'Falta URL Rewrite de IIS. Ejecuta 02-requisitos.ps1' }
$mysqlExe = Join-Path $mysqlBin 'mysql.exe'
$mysqlService = Get-Service -Name 'MySQL*', 'MariaDB*' -ErrorAction SilentlyContinue | Select-Object -First 1
Write-Ok "Todo listo. URL publica: $PublicUrl"

foreach ($dir in $BT.Root, $BT.Config, $BT.Logs, $BT.Backups) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

# ================================================================ 2. Backend
Write-Step 'Instalando dependencias del backend (Python)'
Install-BackendDeps
Write-Ok 'Dependencias instaladas'

# ================================================================ 3. Base de datos + .env
Write-Step 'Base de datos MySQL'
$envExists = Test-Path $BT.EnvFile
$needsRoot = $true
if ($envExists -and -not $RegenerarEnv) {
    $db = Get-DbFromEnv
    $cnf = New-MySqlDefaultsFile $db.User $db.Pass $db.Host $db.Port
    & $mysqlExe "--defaults-extra-file=$cnf" -e 'SELECT 1' $db.Name *> $null
    $needsRoot = ($LASTEXITCODE -ne 0)
    Remove-Item $cnf -Force
    if (-not $needsRoot) { Write-Ok "La base '$($db.Name)' y el usuario '$($db.User)' ya funcionan" }
} else {
    $db = @{ User = $BT.DbUser; Pass = (New-RandomSecret 32); Host = '127.0.0.1'; Port = '3306'; Name = $BT.DbName }
}

if ($needsRoot) {
    $secure = Read-Host "Contrasena de 'root' de MySQL (la que pusiste al instalar MySQL)" -AsSecureString
    $rootPass = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
    $cnf = New-MySqlDefaultsFile 'root' $rootPass '127.0.0.1' $db.Port
    $u = $db.User; $p = $db.Pass.Replace("'", "''"); $n = $db.Name
    $sql = "CREATE DATABASE IF NOT EXISTS ``$n`` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci; " +
           "CREATE USER IF NOT EXISTS '$u'@'localhost' IDENTIFIED BY '$p'; ALTER USER '$u'@'localhost' IDENTIFIED BY '$p'; " +
           "CREATE USER IF NOT EXISTS '$u'@'127.0.0.1' IDENTIFIED BY '$p'; ALTER USER '$u'@'127.0.0.1' IDENTIFIED BY '$p'; " +
           "GRANT ALL PRIVILEGES ON ``$n``.* TO '$u'@'localhost'; GRANT ALL PRIVILEGES ON ``$n``.* TO '$u'@'127.0.0.1'; FLUSH PRIVILEGES;"
    try { Invoke-Native 'Crear base de datos y usuario' { & $mysqlExe "--defaults-extra-file=$cnf" -e $sql } }
    finally { Remove-Item $cnf -Force -ErrorAction SilentlyContinue; $rootPass = $null }
    Write-Ok "Base '$n' y usuario '$u' listos (el usuario solo puede entrar desde el propio servidor)"
}

if (-not $envExists -or $RegenerarEnv) {
    Write-Step 'Creando backend\.env (configuracion de produccion)'
    Write-Host '    Datos del correo que envia los codigos 2FA y la recuperacion de contrasena.'
    Write-Host '    Para Gmail: servidor smtp.gmail.com y una CONTRASENA DE APLICACION (no la clave normal).'
    $smtpHost = Read-Host '    Servidor SMTP [smtp.gmail.com]'
    if (-not $smtpHost) { $smtpHost = 'smtp.gmail.com' }
    $smtpUser = Read-Host '    Correo remitente (ej. biomedictrack@gmail.com)'
    $smtpSecure = Read-Host '    Contrasena de aplicacion del correo' -AsSecureString
    $smtpPass = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($smtpSecure))

    $jwtBytes = New-Object byte[] 32
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($jwtBytes)
    $values = [ordered]@{
        ENVIRONMENT        = 'production'
        DEBUG              = 'false'
        DATABASE_URL       = "mysql+pymysql://$($db.User):$([Uri]::EscapeDataString($db.Pass))@127.0.0.1:$($db.Port)/$($db.Name)"
        JWT_SECRET_KEY     = (($jwtBytes | ForEach-Object { $_.ToString('x2') }) -join '')
        CORS_ORIGINS       = $PublicUrl
        FRONTEND_URL       = $PublicUrl
        DEV_2FA_CODE       = ''
        SMTP_HOST          = $smtpHost
        SMTP_PORT          = '587'
        SMTP_SECURE        = 'false'
        SMTP_USER          = $smtpUser
        SMTP_PASS          = $smtpPass
        SMTP_FROM          = "BiomedicTrack <$smtpUser>"
        ENABLE_SCHEDULER   = 'true'
    }
    $template = Get-Content (Join-Path $BT.Backend '.env.production.example')
    $lines = foreach ($line in $template) {
        $key = ($line -split '=', 2)[0].Trim()
        if (-not $line.TrimStart().StartsWith('#') -and $values.Contains($key)) { "$key=$($values[$key])"; $values.Remove($key) }
        else { $line }
    }
    $lines = @($lines) + @($values.Keys | ForEach-Object { "$_=$($values[$_])" })
    [IO.File]::WriteAllLines($BT.EnvFile, [string[]]$lines, (New-Object Text.UTF8Encoding($false)))
    $smtpPass = $null
    # Solo administradores y el sistema pueden leer el .env (tiene claves)
    & icacls $BT.EnvFile /inheritance:r /grant:r 'Administrators:F' /grant:r 'SYSTEM:F' /Q | Out-Null
    Write-Ok "Creado $($BT.EnvFile)"
} else {
    Write-Warn "Se conserva el .env existente. Verifica que CORS_ORIGINS y FRONTEND_URL sean $PublicUrl"
}

Write-Step 'Validando configuracion'
Test-BackendConfig
Write-Step 'Creando/actualizando tablas'
Invoke-Migrations
Write-Ok 'Base de datos al dia'

# ================================================================ 4. web.config + frontend
Write-Step 'Compilando el frontend (tarda unos minutos)'
$redirect = ''
if (-not $SinHttps) {
    $target = if ($HttpsPort -eq 443) { 'https://{SERVER_NAME}/{R:1}' } else { "https://{SERVER_NAME}:$HttpsPort/{R:1}" }
    $redirect = @"
        <rule name="HTTP a HTTPS" stopProcessing="true">
          <match url="(.*)" />
          <conditions><add input="{HTTPS}" pattern="off" /></conditions>
          <action type="Redirect" url="$target" redirectType="Permanent" />
        </rule>
"@
}
$wc = (Get-Content (Join-Path $PSScriptRoot 'iis\web.config.template') -Raw).
    Replace('{{HTTPS_REDIRECT}}', $redirect).Replace('{{API_PORT}}', [string]$BT.ApiPort)
[IO.File]::WriteAllText((Join-Path $BT.Config 'web.config'), $wc, (New-Object Text.UTF8Encoding($false)))
Publish-Frontend
Write-Ok "Frontend publicado en $($BT.Dist)"

# ================================================================ 5. Servicio de Windows del backend
Write-Step "Servicio de Windows '$($BT.ServiceName)'"
$svc = $BT.ServiceName
if (-not (Get-Service $svc -ErrorAction SilentlyContinue)) {
    Invoke-Native 'nssm install' { & nssm install $svc $BT.VenvPy | Out-Null }
} else {
    & nssm stop $svc | Out-Null
}
$nssmSettings = [ordered]@{
    Application         = $BT.VenvPy
    AppParameters       = "-m uvicorn app.main:app --host 127.0.0.1 --port $($BT.ApiPort) --workers 1 --proxy-headers"
    AppDirectory        = $BT.Backend
    DisplayName         = 'BiomedicTrack API'
    Description         = 'Backend FastAPI de BiomedicTrack (C:\BiomedicTrack)'
    Start               = 'SERVICE_DELAYED_AUTO_START'
    AppStdout           = (Join-Path $BT.Logs 'backend.log')
    AppStderr           = (Join-Path $BT.Logs 'backend.log')
    AppRotateFiles      = '1'
    AppRotateOnline     = '1'
    AppRotateBytes      = '10485760'
    AppEnvironmentExtra = 'PYTHONUNBUFFERED=1'
    AppExit             = 'Default Restart'
    AppRestartDelay     = '5000'
}
foreach ($k in $nssmSettings.Keys) {
    if ($k -eq 'AppExit') { & nssm set $svc AppExit Default Restart | Out-Null }
    else { & nssm set $svc $k $nssmSettings[$k] | Out-Null }
}
if ($mysqlService) { & nssm set $svc DependOnService $mysqlService.Name | Out-Null }
& nssm start $svc | Out-Null
if (Wait-Backend 40) { Write-Ok 'Backend corriendo en 127.0.0.1:8000' }
else { Write-Fail "El backend no responde. Revisa $($BT.Logs)\backend.log"; throw 'Backend sin respuesta' }

# ================================================================ 6. IIS
Write-Step "Sitio de IIS '$($BT.SiteName)'"
Import-Module WebAdministration
$conflict = Get-Website | Where-Object { $_.Name -ne $BT.SiteName -and $_.State -eq 'Started' -and
    ($_.Bindings.Collection | Where-Object { $_.bindingInformation -match ":($HttpPort|$HttpsPort):$" }) }
foreach ($site in $conflict) {
    if ($site.Name -eq 'Default Web Site') {
        Stop-Website -Name $site.Name
        Set-ItemProperty "IIS:\Sites\$($site.Name)" -Name serverAutoStart -Value $false
        Write-Warn "Se detuvo el sitio de ejemplo 'Default Web Site' que usaba el mismo puerto"
    } else {
        throw "El sitio '$($site.Name)' ya usa el puerto $HttpPort o $HttpsPort. Pide a TI otro puerto y usa -HttpPort/-HttpsPort."
    }
}
if (-not (Test-Path "IIS:\AppPools\$($BT.SiteName)")) { New-WebAppPool -Name $BT.SiteName | Out-Null }
Set-ItemProperty "IIS:\AppPools\$($BT.SiteName)" -Name managedRuntimeVersion -Value ''
if (Test-Path "IIS:\Sites\$($BT.SiteName)") {
    Set-ItemProperty "IIS:\Sites\$($BT.SiteName)" -Name physicalPath -Value $BT.Dist
} else {
    New-Website -Name $BT.SiteName -PhysicalPath $BT.Dist -Port $HttpPort -ApplicationPool $BT.SiteName | Out-Null
}

if (-not $SinHttps) {
    if (-not $CertThumbprint) {
        $cert = Get-ChildItem Cert:\LocalMachine\My | Where-Object { $_.FriendlyName -eq 'BiomedicTrack' -and $_.Subject -eq "CN=$Direccion" -and $_.NotAfter -gt (Get-Date) } | Select-Object -First 1
        if (-not $cert) {
            $ip = $null
            $certArgs = @{ CertStoreLocation = 'Cert:\LocalMachine\My'; FriendlyName = 'BiomedicTrack'; NotAfter = (Get-Date).AddYears(5); KeyExportPolicy = 'Exportable' }
            if ([Net.IPAddress]::TryParse($Direccion, [ref]$ip)) {
                $cert = New-SelfSignedCertificate @certArgs -Subject "CN=$Direccion" -TextExtension @("2.5.29.17={text}IPAddress=$Direccion")
            } else {
                $cert = New-SelfSignedCertificate @certArgs -DnsName $Direccion -Subject "CN=$Direccion"
            }
            Write-Warn 'Se creo un certificado AUTOFIRMADO: el navegador mostrara una advertencia la primera vez (ver GUIA.md)'
        }
        $CertThumbprint = $cert.Thumbprint
        Export-Certificate -Cert $cert -FilePath (Join-Path $BT.Config 'biomedictrack.cer') | Out-Null
    }
    if (-not (Get-WebBinding -Name $BT.SiteName -Protocol https)) {
        New-WebBinding -Name $BT.SiteName -Protocol https -Port $HttpsPort -IPAddress '*'
    }
    $binding = Get-WebBinding -Name $BT.SiteName -Protocol https
    try { $binding.AddSslCertificate($CertThumbprint, 'My') }
    catch { Write-Warn "No se pudo asociar el certificado al puerto $HttpsPort (quiza ya hay otro): $($_.Exception.Message)" }
}
Start-Website -Name $BT.SiteName -ErrorAction SilentlyContinue
Write-Ok "Sitio publicado en $PublicUrl"

# ================================================================ 7. Firewall
Write-Step 'Firewall de Windows'
$ports = @($HttpPort); if (-not $SinHttps) { $ports += $HttpsPort }
if (-not (Get-NetFirewallRule -Name 'BiomedicTrack-Web' -ErrorAction SilentlyContinue)) {
    New-NetFirewallRule -Name 'BiomedicTrack-Web' -DisplayName 'BiomedicTrack (web)' -Direction Inbound `
        -Protocol TCP -LocalPort $ports -Action Allow | Out-Null
} else {
    Set-NetFirewallRule -Name 'BiomedicTrack-Web' -LocalPort $ports
}
Write-Ok "Abiertos los puertos $($ports -join ', '). MySQL (3306) y el backend (8000) NO quedan expuestos."

# ================================================================ 8. Respaldo diario
Write-Step 'Respaldo automatico diario de la base de datos (2:00 a. m.)'
$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot '05-respaldo.ps1')`""
$trigger = New-ScheduledTaskTrigger -Daily -At '2:00'
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
Register-ScheduledTask -TaskName 'BiomedicTrack - Respaldo BD' -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
Write-Ok "Respaldos en $($BT.Backups) (se guardan $($BT.BackupDays) dias)"

# ================================================================ 9. Prueba final
Write-Step 'Prueba final'
$apiCode = if ($SinHttps) { Get-HttpStatus "http://127.0.0.1:$HttpPort/api/dashboard/stats" } else { Get-HttpStatus "https://127.0.0.1:$HttpsPort/api/dashboard/stats" }
if ($apiCode -in 401, 403) { Write-Ok "IIS -> backend funciona (respuesta $apiCode = pide iniciar sesion, correcto)" }
else { Write-Warn "La prueba de /api respondio $apiCode. Revisa la GUIA (problemas frecuentes)." }

Write-Host @"

================================================================
  BiomedicTrack instalado
  Abrir en el navegador:  $PublicUrl
  Servicio backend:       $($BT.ServiceName)   (logs: $($BT.Logs)\backend.log)
  Configuracion:          $($BT.EnvFile)
  Respaldos:              $($BT.Backups)

  Siguiente paso: crear el primer usuario de Gerencia desde
  $PublicUrl/registro con un correo REAL (GUIA.md, paso 7).
================================================================
"@ -ForegroundColor Green
