# Paso 2: instala lo que necesita el servidor (IIS, Python, Node, NSSM, SSH).
# MySQL se instala aparte con su instalador grafico (ver GUIA.md).
# Uso (PowerShell como Administrador):  .\02-requisitos.ps1
#   -SinSSH       no instala el servidor SSH (no podras usar WinSCP ni el tunel de HeidiSQL)
#   -ConHeidiSQL  instala tambien HeidiSQL dentro del servidor

param(
    [switch]$SinSSH,
    [switch]$ConHeidiSQL
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\config.ps1"
Assert-Admin

# ---------------------------------------------------------------- IIS
Write-Step 'IIS (servidor web)'
$iisFeatures = @('Web-Server', 'Web-Static-Content', 'Web-Default-Doc', 'Web-Http-Errors',
                 'Web-Http-Logging', 'Web-Stat-Compression', 'Web-Filtering', 'Web-Mgmt-Console')
if (Get-Command Install-WindowsFeature -ErrorAction SilentlyContinue) {
    Install-WindowsFeature -Name $iisFeatures | Out-Null
} else {
    # Windows de escritorio (por si se prueba en un PC normal)
    Enable-WindowsOptionalFeature -Online -All -NoRestart -FeatureName `
        IIS-WebServerRole, IIS-WebServer, IIS-StaticContent, IIS-DefaultDocument, IIS-HttpErrors, IIS-ManagementConsole | Out-Null
}
Write-Ok 'IIS instalado'

# ---------------------------------------------------------------- SSH
if (-not $SinSSH) {
    Write-Step 'Servidor OpenSSH (para WinSCP y HeidiSQL desde otro computador)'
    $cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
    if ($cap -and $cap.State -ne 'Installed') { Add-WindowsCapability -Online -Name $cap.Name | Out-Null }
    Set-Service sshd -StartupType Automatic
    Start-Service sshd
    if (-not (Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue)) {
        New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH Server (sshd)' `
            -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 | Out-Null
    }
    # Al entrar por SSH se abre PowerShell en vez de cmd
    New-ItemProperty -Path 'HKLM:\SOFTWARE\OpenSSH' -Name DefaultShell -Force `
        -Value "$env:windir\System32\WindowsPowerShell\v1.0\powershell.exe" -PropertyType String | Out-Null
    Write-Ok 'SSH activo en el puerto 22'
}

# ---------------------------------------------------------------- Chocolatey
Write-Step 'Chocolatey (instalador de programas por consola)'
if (-not (Find-Exe 'choco')) {
    Set-ExecutionPolicy Bypass -Scope Process -Force
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072
    Invoke-Expression ((New-Object Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
    Update-PathFromRegistry
}
Write-Ok 'Chocolatey listo'

# ---------------------------------------------------------------- Programas
Write-Step 'Git, Python 3.13, Node.js LTS, NSSM, URL Rewrite y ARR para IIS'
$packages = @('git', 'python313', 'nodejs-lts', 'nssm', 'urlrewrite', 'iis-arr')
if ($ConHeidiSQL) { $packages += 'heidisql' }
foreach ($pkg in $packages) {
    Write-Host "    instalando $pkg ..."
    & choco install $pkg -y --no-progress --limit-output | Out-Null
    if ($LASTEXITCODE -notin 0, 1641, 3010) { throw "No se pudo instalar $pkg (codigo $LASTEXITCODE)" }
}
Update-PathFromRegistry
Write-Ok ($packages -join ', ')

# ---------------------------------------------------------------- Proxy de IIS (ARR)
Write-Step 'Activando el proxy de IIS (para que /api llegue al backend)'
Import-Module WebAdministration
Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter 'system.webServer/proxy' -Name 'enabled' -Value 'True'
Set-WebConfigurationProperty -PSPath 'MACHINE/WEBROOT/APPHOST' -Filter 'system.webServer/proxy' -Name 'preserveHostHeader' -Value 'True'
Write-Ok 'Proxy habilitado'

# ---------------------------------------------------------------- MySQL
Write-Step 'MySQL'
if (Find-MySqlBin) {
    Write-Ok "MySQL encontrado en $(Find-MySqlBin)"
} else {
    Write-Warn 'MySQL NO esta instalado. Instalalo con el instalador oficial (GUIA.md, paso 5) y luego sigue con 03-instalar.ps1'
}

Write-Host "`nListo. CIERRA esta ventana de PowerShell y abre una nueva (como Administrador) antes del paso 3." -ForegroundColor Green
