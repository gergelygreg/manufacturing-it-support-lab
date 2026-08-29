<#
.SYNOPSIS
    Pannon Manufacturing munkaállomás gyorsdiagnosztika.

.DESCRIPTION
    L1/L2 IT support célú diagnosztikai script Windows 11
    munkaállomásokhoz.

    Ellenőrzi többek között:
    - gép és operációs rendszer adatait
    - aktuális felhasználót
    - domain tagságot és secure channelt
    - IPv4, gateway és DNS konfigurációt
    - Domain Controller elérhetőségét
    - DNS névfeloldást
    - SFC TCP és HTTP elérhetőségét
    - rendszermeghajtó szabad kapacitását
    - SFC desktop shortcut jelenlétét

.NOTES
    Projekt: Pannon Manufacturing IT Support Lab
#>

$ErrorActionPreference = "Continue"

# ------------------------------------------------------------
# Labor konfiguráció
# ------------------------------------------------------------

$DomainName = "pannon.local"

$DomainControllerName = "dc01.pannon.local"
$DomainControllerIP   = "192.168.50.10"

$SfcHost = "sfc.pannon.local"
$SfcPort = 8080

$SfcHealthUrl = "http://${SfcHost}:${SfcPort}/health"
$SfcStatusUrl = "http://${SfcHost}:${SfcPort}/api/status"

$SfcShortcut = "C:\Users\Public\Desktop\Pannon Shop Floor Control.url"


# ------------------------------------------------------------
# Segédfüggvények
# ------------------------------------------------------------

function Write-Section {
    param(
        [Parameter(Mandatory)]
        [string]$Title
    )

    Write-Host ""
    Write-Host "============================================================"
    Write-Host " $Title"
    Write-Host "============================================================"
}


function Write-Check {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [bool]$Success,

        [string]$Details = ""
    )

    $status = if ($Success) { "[OK]" } else { "[HIBA]" }

    if ($Details) {
        Write-Host ("{0,-7} {1,-32} {2}" -f $status, $Name, $Details)
    }
    else {
        Write-Host ("{0,-7} {1}" -f $status, $Name)
    }
}


# ------------------------------------------------------------
# Fejléc
# ------------------------------------------------------------

Write-Host ""
Write-Host "PANNON MANUFACTURING - WORKSTATION DIAGNOSTICS"
Write-Host "Futás időpontja: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"


# ------------------------------------------------------------
# 1. Munkaállomás
# ------------------------------------------------------------

Write-Section "1. MUNKAÁLLOMÁS"

$computerSystem = Get-CimInstance Win32_ComputerSystem
$operatingSystem = Get-CimInstance Win32_OperatingSystem

Write-Host "Hostname          : $env:COMPUTERNAME"
Write-Host "Felhasználó       : $env:USERDOMAIN\$env:USERNAME"
Write-Host "Windows           : $($operatingSystem.Caption)"
Write-Host "Build             : $($operatingSystem.BuildNumber)"
Write-Host "Domain            : $($computerSystem.Domain)"
Write-Host "Domain tag        : $($computerSystem.PartOfDomain)"
Write-Host "Utolsó boot       : $($operatingSystem.LastBootUpTime)"

$uptime = (Get-Date) - $operatingSystem.LastBootUpTime

Write-Host ("Uptime            : {0} nap {1} óra {2} perc" -f `
    $uptime.Days,
    $uptime.Hours,
    $uptime.Minutes)


# ------------------------------------------------------------
# 2. Felhasználói jogosultság
# ------------------------------------------------------------

Write-Section "2. FELHASZNÁLÓI JOGOSULTSÁG"

$currentIdentity = [Security.Principal.WindowsIdentity]::GetCurrent()

$principal = New-Object Security.Principal.WindowsPrincipal($currentIdentity)

$isLocalAdmin = $principal.IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)

Write-Host "Bejelentkezett user : $($currentIdentity.Name)"
Write-Host "Local Administrator : $isLocalAdmin"


# ------------------------------------------------------------
# 3. Active Directory
# ------------------------------------------------------------

Write-Section "3. ACTIVE DIRECTORY"

Write-Check `
    -Name "Domain tagság" `
    -Success $computerSystem.PartOfDomain `
    -Details $computerSystem.Domain

if ($computerSystem.PartOfDomain) {

    try {
        $secureChannel = Test-ComputerSecureChannel -ErrorAction Stop

        Write-Check `
            -Name "Secure channel" `
            -Success $secureChannel `
            -Details "Domain: $DomainName"
    }
    catch {
        Write-Check `
            -Name "Secure channel" `
            -Success $false `
            -Details $_.Exception.Message
    }
}


# ------------------------------------------------------------
# 4. Hálózati konfiguráció
# ------------------------------------------------------------

Write-Section "4. HÁLÓZATI KONFIGURÁCIÓ"

$networkConfig = Get-NetIPConfiguration |
    Where-Object {
        $_.IPv4Address -and $_.IPv4DefaultGateway
    } |
    Select-Object -First 1

if ($networkConfig) {

    $interfaceAlias = $networkConfig.InterfaceAlias
    $ipv4Address = $networkConfig.IPv4Address.IPAddress
    $gateway = $networkConfig.IPv4DefaultGateway.NextHop

    $dnsServers = (
        Get-DnsClientServerAddress `
            -InterfaceAlias $interfaceAlias `
            -AddressFamily IPv4
    ).ServerAddresses

    Write-Host "Interface          : $interfaceAlias"
    Write-Host "IPv4               : $ipv4Address"
    Write-Host "Default Gateway    : $gateway"
    Write-Host "DNS                : $($dnsServers -join ', ')"

    $isApipa = $ipv4Address -like "169.254.*"

    Write-Check `
        -Name "Érvényes IPv4 cím" `
        -Success (-not $isApipa) `
        -Details $ipv4Address
}
else {

    Write-Check `
        -Name "Aktív IPv4 kapcsolat" `
        -Success $false `
        -Details "Nem található gateway-jel rendelkező aktív adapter."
}


# ------------------------------------------------------------
# 5. Domain Controller
# ------------------------------------------------------------

Write-Section "5. DOMAIN CONTROLLER"

$dcPing = Test-Connection `
    -ComputerName $DomainControllerIP `
    -Count 1 `
    -Quiet `
    -ErrorAction SilentlyContinue

Write-Check `
    -Name "DC01 ICMP" `
    -Success $dcPing `
    -Details $DomainControllerIP


try {

    $dcDns = Resolve-DnsName `
        $DomainControllerName `
        -Type A `
        -ErrorAction Stop |
        Select-Object -First 1

    Write-Check `
        -Name "DC01 DNS" `
        -Success $true `
        -Details "$DomainControllerName -> $($dcDns.IPAddress)"
}
catch {

    Write-Check `
        -Name "DC01 DNS" `
        -Success $false `
        -Details $_.Exception.Message
}


# ------------------------------------------------------------
# 6. Shop Floor Control
# ------------------------------------------------------------

Write-Section "6. SHOP FLOOR CONTROL"

try {

    $sfcDns = Resolve-DnsName `
        $SfcHost `
        -Type A `
        -ErrorAction Stop |
        Select-Object -First 1

    Write-Check `
        -Name "SFC DNS" `
        -Success $true `
        -Details "$SfcHost -> $($sfcDns.IPAddress)"
}
catch {

    Write-Check `
        -Name "SFC DNS" `
        -Success $false `
        -Details $_.Exception.Message
}


$sfcTcp = Test-NetConnection `
    $SfcHost `
    -Port $SfcPort `
    -InformationLevel Quiet `
    -WarningAction SilentlyContinue

Write-Check `
    -Name "SFC TCP $SfcPort" `
    -Success $sfcTcp `
    -Details "${SfcHost}:${SfcPort}"


try {

    $health = Invoke-RestMethod `
        -Uri $SfcHealthUrl `
        -Method Get `
        -TimeoutSec 5 `
        -ErrorAction Stop

    Write-Check `
        -Name "SFC Health" `
        -Success ($health.status -eq "ONLINE") `
        -Details "Status: $($health.status)"
}
catch {

    Write-Check `
        -Name "SFC Health" `
        -Success $false `
        -Details $_.Exception.Message
}


try {

    $sfcStatus = Invoke-RestMethod `
        -Uri $SfcStatusUrl `
        -Method Get `
        -TimeoutSec 5 `
        -ErrorAction Stop

    Write-Check `
        -Name "SFC alkalmazás" `
        -Success ($sfcStatus.status -eq "READY") `
        -Details "Line=$($sfcStatus.line), WorkOrder=$($sfcStatus.workOrder), Status=$($sfcStatus.status)"
}
catch {

    Write-Check `
        -Name "SFC alkalmazás" `
        -Success $false `
        -Details $_.Exception.Message
}


$shortcutExists = Test-Path $SfcShortcut

Write-Check `
    -Name "SFC shortcut" `
    -Success $shortcutExists `
    -Details $SfcShortcut


# ------------------------------------------------------------
# 7. Rendszermeghajtó
# ------------------------------------------------------------

Write-Section "7. TÁRHELY"

$systemDrive = Get-CimInstance Win32_LogicalDisk `
    -Filter "DeviceID='C:'"

$freeGB = [math]::Round($systemDrive.FreeSpace / 1GB, 2)
$totalGB = [math]::Round($systemDrive.Size / 1GB, 2)

$freePercent = [math]::Round(
    ($systemDrive.FreeSpace / $systemDrive.Size) * 100,
    1
)

Write-Host "C: összesen       : $totalGB GB"
Write-Host "C: szabad          : $freeGB GB"
Write-Host "C: szabad %        : $freePercent %"

Write-Check `
    -Name "Szabad lemezterület" `
    -Success ($freePercent -ge 15) `
    -Details "$freeGB GB ($freePercent %)"


# ------------------------------------------------------------
# Összegzés
# ------------------------------------------------------------

Write-Section "DIAGNOSZTIKA BEFEJEZVE"

Write-Host "Gép: $env:COMPUTERNAME"
Write-Host "Idő: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host ""
