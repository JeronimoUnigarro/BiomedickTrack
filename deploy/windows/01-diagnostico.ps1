# Paso 1: muestra que servidor es y si esta listo. No instala ni cambia nada.
# Uso (PowerShell como Administrador):  .\01-diagnostico.ps1

. "$PSScriptRoot\config.ps1"
$out = New-Object System.Collections.Generic.List[string]
function Add-Line([string]$Text) { $out.Add($Text); Write-Host $Text }

Add-Line "===== Diagnostico BiomedicTrack - $(Get-Date -Format 'yyyy-MM-dd HH:mm') ====="

$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem
Add-Line "Sistema operativo : $($os.Caption) (build $($os.BuildNumber))"
Add-Line "Nombre del equipo : $($env:COMPUTERNAME)   Dominio: $($cs.Domain)"
Add-Line "Fabricante/modelo : $($cs.Manufacturer) / $($cs.Model)"
Add-Line ("Memoria RAM       : {0:N1} GB" -f ($cs.TotalPhysicalMemory / 1GB))
$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
Add-Line ("Disco C: libre    : {0:N1} GB de {1:N1} GB" -f ($disk.FreeSpace / 1GB), ($disk.Size / 1GB))

Add-Line ''
Add-Line 'Direcciones IP (IPv4):'
Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } |
    ForEach-Object { Add-Line "  $($_.IPAddress)  ($($_.InterfaceAlias))" }

Add-Line ''
Add-Line 'Acceso remoto:'
$rdp = (Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -ErrorAction SilentlyContinue).fDenyTSConnections
Add-Line ("  Escritorio remoto (RDP): " + $(if ($rdp -eq 0) { 'habilitado' } else { 'DESHABILITADO' }))
$ssh = Get-Service sshd -ErrorAction SilentlyContinue
Add-Line ("  Servidor SSH (WinSCP/HeidiSQL): " + $(if ($ssh) { $ssh.Status } else { 'no instalado' }))

Add-Line ''
Add-Line 'Software:'
$iis = Get-Service W3SVC -ErrorAction SilentlyContinue
Add-Line ("  IIS            : " + $(if ($iis) { $iis.Status } else { 'no instalado' }))
if ($iis) {
    Import-Module WebAdministration -ErrorAction SilentlyContinue
    Get-Website -ErrorAction SilentlyContinue | ForEach-Object {
        $b = ($_.Bindings.Collection | ForEach-Object { $_.bindingInformation + ' ' + $_.protocol }) -join ', '
        Add-Line "     sitio '$($_.Name)' [$($_.State)] -> $b"
    }
    Add-Line ("  URL Rewrite    : " + $(if (Test-Path "$env:windir\System32\inetsrv\rewrite.dll") { 'si' } else { 'no' }))
    Add-Line ("  ARR (proxy)    : " + $(if (Test-Path "$env:ProgramFiles\IIS\Application Request Routing") { 'si' } else { 'no' }))
}
$mysqlBin = Find-MySqlBin
Add-Line ("  MySQL          : " + $(if ($mysqlBin) { $mysqlBin } else { 'no encontrado' }))
Get-Service -Name 'MySQL*', 'MariaDB*' -ErrorAction SilentlyContinue | ForEach-Object { Add-Line "     servicio $($_.Name): $($_.Status)" }
foreach ($tool in 'python', 'node', 'npm', 'git', 'nssm', 'choco') {
    $p = Find-Exe $tool
    $v = ''
    if ($p -and $tool -in 'python', 'node', 'git') { $v = (& $p --version 2>&1 | Select-Object -First 1) }
    Add-Line ("  {0,-14} : {1} {2}" -f $tool, $(if ($p) { $p } else { 'no instalado' }), $v)
}

Add-Line ''
Add-Line 'Puertos en uso (80, 443, 3306, 8000):'
$listen = Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 80, 443, 3306, 8000 }
if (-not $listen) { Add-Line '  ninguno ocupado' }
foreach ($c in ($listen | Sort-Object LocalPort -Unique)) {
    $proc = (Get-Process -Id $c.OwningProcess -ErrorAction SilentlyContinue).ProcessName
    Add-Line "  puerto $($c.LocalPort) usado por $proc"
}

Add-Line ''
Add-Line "Carpeta BiomedicTrack ($($BT.Root)): $(if (Test-Path $BT.Root) { 'existe' } else { 'aun no existe' })"

New-Item -ItemType Directory -Force -Path $BT.Root | Out-Null
$file = Join-Path $BT.Root 'diagnostico.txt'
$out | Set-Content -Path $file -Encoding UTF8
Write-Host "`nResultado guardado en $file" -ForegroundColor Green
