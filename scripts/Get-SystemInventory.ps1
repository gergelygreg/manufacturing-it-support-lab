<#
.SYNOPSIS
    Pannon Manufacturing rendszer- és eszközleltár.

.DESCRIPTION
    Windows munkaállomás hardver-, operációs rendszer-,
    domain- és hálózati adatainak összegyűjtése.

    Alkalmas:
    - workstation inventory készítésére
    - asset nyilvántartás támogatására
    - IT eszközátadás dokumentálására
    - L1/L2 support alapinformációk gyűjtésére

.PARAMETER AssetID
    Opcionális vállalati asset azonosító.

.PARAMETER OutputPath
    Opcionális CSV kimeneti fájl elérési útja.

.EXAMPLE
    .\Get-SystemInventory.ps1

.EXAMPLE
    .\Get-SystemInventory.ps1 -AssetID "PANNON-SF-002"

.EXAMPLE
    .\Get-SystemInventory.ps1 `
        -AssetID "PANNON-SF-002" `
        -OutputPath "C:\Temp\system-inventory.csv"

.NOTES
    Projekt: Pannon Manufacturing IT Support Lab
#>

param(
    [string]$AssetID = "",
    [string]$OutputPath = ""
)

$ErrorActionPreference = "Stop"


# ------------------------------------------------------------
# CIM adatok
# ------------------------------------------------------------

try {
    $computerSystem = Get-CimInstance Win32_ComputerSystem
    $bios           = Get-CimInstance Win32_BIOS
    $operatingSystem = Get-CimInstance Win32_OperatingSystem
    $processor      = Get-CimInstance Win32_Processor |
        Select-Object -First 1

    $systemDrive = Get-CimInstance Win32_LogicalDisk `
        -Filter "DeviceID='C:'"
}
catch {
    Write-Error "A rendszeradatok lekérdezése sikertelen: $($_.Exception.Message)"
    exit 1
}


# ------------------------------------------------------------
# Hálózati adapter
# ------------------------------------------------------------

$networkConfig = Get-NetIPConfiguration -ErrorAction SilentlyContinue |
    Where-Object {
        $_.IPv4Address -and $_.IPv4DefaultGateway
    } |
    Select-Object -First 1

if (-not $networkConfig) {
    $networkConfig = Get-NetIPConfiguration -ErrorAction SilentlyContinue |
        Where-Object {
            $_.IPv4Address
        } |
        Select-Object -First 1
}


$interfaceAlias = $null
$ipv4Address    = $null
$prefixLength   = $null
$gateway        = $null
$macAddress     = $null
$dnsServers     = $null

if ($networkConfig) {

    $interfaceAlias = $networkConfig.InterfaceAlias

    $ipv4 = $networkConfig.IPv4Address |
        Select-Object -First 1

    if ($ipv4) {
        $ipv4Address  = $ipv4.IPAddress
        $prefixLength = $ipv4.PrefixLength
    }

    if ($networkConfig.IPv4DefaultGateway) {
        $gateway = $networkConfig.IPv4DefaultGateway.NextHop
    }

    $adapter = Get-NetAdapter `
        -InterfaceIndex $networkConfig.InterfaceIndex `
        -ErrorAction SilentlyContinue

    if ($adapter) {
        $macAddress = $adapter.MacAddress
    }

    $dnsServers = (
        Get-DnsClientServerAddress `
            -InterfaceIndex $networkConfig.InterfaceIndex `
            -AddressFamily IPv4 `
            -ErrorAction SilentlyContinue
    ).ServerAddresses
}


# ------------------------------------------------------------
# Számított értékek
# ------------------------------------------------------------

$totalRamGB = [math]::Round(
    $computerSystem.TotalPhysicalMemory / 1GB,
    2
)

$diskTotalGB = [math]::Round(
    $systemDrive.Size / 1GB,
    2
)

$diskFreeGB = [math]::Round(
    $systemDrive.FreeSpace / 1GB,
    2
)

$diskFreePercent = if ($systemDrive.Size -gt 0) {
    [math]::Round(
        ($systemDrive.FreeSpace / $systemDrive.Size) * 100,
        1
    )
}
else {
    0
}

$lastBoot = $operatingSystem.LastBootUpTime
$uptime   = (Get-Date) - $lastBoot

$loggedOnUser = $computerSystem.UserName

if ([string]::IsNullOrWhiteSpace($loggedOnUser)) {
    try {
        $loggedOnUser = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
    }
    catch {
        $loggedOnUser = "$env:USERDOMAIN\$env:USERNAME"
    }
}

$isVirtualMachine =
    ($computerSystem.Model -match "Virtual") -or
    ($computerSystem.Manufacturer -match "VMware|Microsoft Corporation|Xen|QEMU")


# ------------------------------------------------------------
# Inventory objektum
# ------------------------------------------------------------

$inventory = [PSCustomObject]@{
    CollectionTime      = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

    AssetID             = $AssetID

    Hostname            = $env:COMPUTERNAME
    Manufacturer        = $computerSystem.Manufacturer
    Model               = $computerSystem.Model
    SerialNumber        = $bios.SerialNumber
    VirtualMachine      = $isVirtualMachine

    WindowsEdition      = $operatingSystem.Caption
    WindowsVersion      = $operatingSystem.Version
    WindowsBuild        = $operatingSystem.BuildNumber

    Domain              = $computerSystem.Domain
    PartOfDomain        = $computerSystem.PartOfDomain
    LoggedOnUser        = $loggedOnUser

    Processor           = $processor.Name
    ProcessorCores      = $processor.NumberOfCores
    LogicalProcessors   = $processor.NumberOfLogicalProcessors
    MemoryGB            = $totalRamGB

    SystemDrive         = "C:"
    DiskTotalGB         = $diskTotalGB
    DiskFreeGB          = $diskFreeGB
    DiskFreePercent     = $diskFreePercent

    NetworkInterface    = $interfaceAlias
    IPv4Address         = $ipv4Address
    PrefixLength        = $prefixLength
    DefaultGateway      = $gateway
    DNSServers          = ($dnsServers -join ";")
    MACAddress          = $macAddress

    BIOSVersion         = ($bios.SMBIOSBIOSVersion)
    LastBootTime        = $lastBoot
    UptimeDays          = [math]::Round($uptime.TotalDays, 2)
}


# ------------------------------------------------------------
# Konzolos kimenet
# ------------------------------------------------------------

Write-Host ""
Write-Host "============================================================"
Write-Host " PANNON MANUFACTURING - SYSTEM INVENTORY"
Write-Host "============================================================"
Write-Host ""

$inventory | Format-List


# ------------------------------------------------------------
# Opcionális CSV export
# ------------------------------------------------------------

if ($OutputPath) {

    try {

        $parentDirectory = Split-Path `
            -Path $OutputPath `
            -Parent

        if (
            $parentDirectory -and
            -not (Test-Path $parentDirectory)
        ) {
            New-Item `
                -ItemType Directory `
                -Path $parentDirectory `
                -Force |
                Out-Null
        }

        $inventory |
            Export-Csv `
                -Path $OutputPath `
                -NoTypeInformation `
                -Encoding UTF8

        Write-Host ""
        Write-Host "[OK] CSV export: $OutputPath"
    }
    catch {
        Write-Host ""
        Write-Host "[HIBA] CSV export sikertelen: $($_.Exception.Message)"
    }
}


Write-Host ""
Write-Host "Inventory lekérdezés befejezve."
Write-Host ""
