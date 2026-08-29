<#
.SYNOPSIS
    Pannon Manufacturing hálózati gyorsdiagnosztika.

.DESCRIPTION
    L1/L2 IT support célú hálózati diagnosztikai script
    Windows 11 munkaállomásokhoz.

    Ellenőrzi:
    - aktív hálózati adapter
    - DHCP állapot és DHCP szerver
    - IPv4 cím és prefix
    - APIPA címzés
    - default gateway
    - DNS szerverek
    - gateway elérhetőség
    - Domain Controller elérhetőség
    - belső DNS feloldás
    - SFC DNS és TCP kapcsolat
    - internet irányú kontrolltesztek
    - kiválasztott route-ok

.NOTES
    Projekt: Pannon Manufacturing IT Support Lab
#>

$ErrorActionPreference = "Continue"

# ------------------------------------------------------------
# Labor konfiguráció
# ------------------------------------------------------------

$ExpectedSubnetPrefix = "192.168.50."
$ExpectedGateway      = "192.168.50.1"
$ExpectedDnsServer    = "192.168.50.10"
$ExpectedDhcpServer   = "192.168.50.10"

$DomainControllerName = "dc01.pannon.local"
$DomainControllerIP   = "192.168.50.10"

$SfcHost              = "sfc.pannon.local"
$SfcPort              = 8080

$InternetTestIP       = "1.1.1.1"
$InternetDnsTest      = "www.microsoft.com"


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
        Write-Host ("{0,-7} {1,-28} {2}" -f $status, $Name, $Details)
    }
    else {
        Write-Host ("{0,-7} {1}" -f $status, $Name)
    }
}


function Write-Info {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [string]$Details = ""
    )

    Write-Host ("{0,-7} {1,-28} {2}" -f "[INFO]", $Name, $Details)
}


# ------------------------------------------------------------
# Fejléc
# ------------------------------------------------------------

Write-Host ""
Write-Host "PANNON MANUFACTURING - NETWORK DIAGNOSTICS"
Write-Host "Gép:             $env:COMPUTERNAME"
Write-Host "Felhasználó:     $env:USERDOMAIN\$env:USERNAME"
Write-Host "Futás időpontja: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"


# ------------------------------------------------------------
# 1. Hálózati adapter
# ------------------------------------------------------------

Write-Section "1. HÁLÓZATI ADAPTER"

$networkConfig = Get-NetIPConfiguration |
    Where-Object {
        $_.IPv4Address
    } |
    Select-Object -First 1

if (-not $networkConfig) {

    Write-Check `
        -Name "Aktív IPv4 adapter" `
        -Success $false `
        -Details "Nem található IPv4 címmel rendelkező adapter."

    Write-Host ""
    Write-Host "A hálózati diagnosztika nem folytatható."
    exit 1
}

$interfaceAlias = $networkConfig.InterfaceAlias
$interfaceIndex = $networkConfig.InterfaceIndex

$adapter = Get-NetAdapter `
    -InterfaceIndex $interfaceIndex `
    -ErrorAction SilentlyContinue

Write-Host "Interface          : $interfaceAlias"
Write-Host "Interface index    : $interfaceIndex"

if ($adapter) {
    Write-Host "Adapter            : $($adapter.InterfaceDescription)"
    Write-Host "Állapot            : $($adapter.Status)"
    Write-Host "Link speed         : $($adapter.LinkSpeed)"

    Write-Check `
        -Name "Adapter állapot" `
        -Success ($adapter.Status -eq "Up") `
        -Details $adapter.Status
}


# ------------------------------------------------------------
# 2. IPv4 és DHCP
# ------------------------------------------------------------

Write-Section "2. IPv4 / DHCP"

$ipv4 = $networkConfig.IPv4Address |
    Select-Object -First 1

$ipv4Address = $ipv4.IPAddress
$prefixLength = $ipv4.PrefixLength

$gateway = if ($networkConfig.IPv4DefaultGateway) {
    $networkConfig.IPv4DefaultGateway.NextHop
}
else {
    $null
}

$ipInterface = Get-NetIPInterface `
    -InterfaceIndex $interfaceIndex `
    -AddressFamily IPv4 `
    -ErrorAction SilentlyContinue

$nicConfig = Get-CimInstance Win32_NetworkAdapterConfiguration |
    Where-Object {
        $_.IPEnabled -and
        $_.InterfaceIndex -eq $interfaceIndex
    } |
    Select-Object -First 1

$dhcpEnabled = $false
$dhcpServer  = $null

if ($nicConfig) {
    $dhcpEnabled = [bool]$nicConfig.DHCPEnabled
    $dhcpServer  = $nicConfig.DHCPServer
}

Write-Host "IPv4               : $ipv4Address/$prefixLength"
Write-Host "Default Gateway    : $(if ($gateway) { $gateway } else { '<nincs>' })"
Write-Host "DHCP enabled       : $dhcpEnabled"
Write-Host "DHCP server        : $(if ($dhcpServer) { $dhcpServer } else { '<nincs>' })"

$isApipa = $ipv4Address -like "169.254.*"

Write-Check `
    -Name "APIPA ellenőrzés" `
    -Success (-not $isApipa) `
    -Details $ipv4Address

Write-Check `
    -Name "PANNON-LAB subnet" `
    -Success ($ipv4Address -like "$ExpectedSubnetPrefix*") `
    -Details "$ipv4Address/$prefixLength"

Write-Check `
    -Name "DHCP engedélyezve" `
    -Success $dhcpEnabled `
    -Details "DHCP=$dhcpEnabled"

if ($dhcpEnabled) {
    Write-Check `
        -Name "DHCP szerver" `
        -Success ($dhcpServer -eq $ExpectedDhcpServer) `
        -Details "$(if ($dhcpServer) { $dhcpServer } else { '<nincs>' })"
}


# ------------------------------------------------------------
# 3. Gateway
# ------------------------------------------------------------

Write-Section "3. DEFAULT GATEWAY"

if ($gateway) {

    Write-Check `
        -Name "Gateway konfiguráció" `
        -Success ($gateway -eq $ExpectedGateway) `
        -Details $gateway

    $gatewayPing = Test-Connection `
        -ComputerName $gateway `
        -Count 1 `
        -Quiet `
        -ErrorAction SilentlyContinue

    Write-Check `
        -Name "Gateway ICMP" `
        -Success $gatewayPing `
        -Details $gateway
}
else {

    Write-Check `
        -Name "Default gateway" `
        -Success $false `
        -Details "Nincs default gateway."
}


# ------------------------------------------------------------
# 4. DNS konfiguráció
# ------------------------------------------------------------

Write-Section "4. DNS"

$dnsServers = (
    Get-DnsClientServerAddress `
        -InterfaceIndex $interfaceIndex `
        -AddressFamily IPv4 `
        -ErrorAction SilentlyContinue
).ServerAddresses

Write-Host "DNS szerverek      : $($dnsServers -join ', ')"

Write-Check `
    -Name "PANNON DNS szerver" `
    -Success ($dnsServers -contains $ExpectedDnsServer) `
    -Details $ExpectedDnsServer


try {

    $dcDns = Resolve-DnsName `
        $DomainControllerName `
        -Type A `
        -ErrorAction Stop |
        Select-Object -First 1

    Write-Check `
        -Name "DC01 névfeloldás" `
        -Success ($dcDns.IPAddress -eq $DomainControllerIP) `
        -Details "$DomainControllerName -> $($dcDns.IPAddress)"
}
catch {

    Write-Check `
        -Name "DC01 névfeloldás" `
        -Success $false `
        -Details $_.Exception.Message
}


try {

    $sfcDns = Resolve-DnsName `
        $SfcHost `
        -Type A `
        -ErrorAction Stop |
        Select-Object -First 1

    $sfcIPAddress = $sfcDns.IPAddress

    Write-Check `
        -Name "SFC névfeloldás" `
        -Success $true `
        -Details "$SfcHost -> $sfcIPAddress"
}
catch {

    $sfcIPAddress = $null

    Write-Check `
        -Name "SFC névfeloldás" `
        -Success $false `
        -Details $_.Exception.Message
}


# ------------------------------------------------------------
# 5. Domain Controller kapcsolat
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

$dcTcp = Test-NetConnection `
    $DomainControllerIP `
    -Port 53 `
    -InformationLevel Quiet `
    -WarningAction SilentlyContinue

Write-Check `
    -Name "DC01 DNS TCP 53" `
    -Success $dcTcp `
    -Details "${DomainControllerIP}:53"


# ------------------------------------------------------------
# 6. Shop Floor Control
# ------------------------------------------------------------

Write-Section "6. SHOP FLOOR CONTROL"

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
        -Uri "http://${SfcHost}:${SfcPort}/health" `
        -TimeoutSec 5 `
        -ErrorAction Stop

    Write-Check `
        -Name "SFC Health" `
        -Success ($health.status -eq "ONLINE") `
        -Details "Status=$($health.status)"
}
catch {

    Write-Check `
        -Name "SFC Health" `
        -Success $false `
        -Details $_.Exception.Message
}


# ------------------------------------------------------------
# 7. Route ellenőrzés
# ------------------------------------------------------------

Write-Section "7. ROUTING"

function Show-Route {
    param(
        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        [string]$RemoteIPAddress
    )

    try {
        $routeResult = Find-NetRoute `
            -RemoteIPAddress $RemoteIPAddress `
            -ErrorAction Stop

        $sourceAddress = $routeResult |
            Where-Object {
                $_.CimClass.CimClassName -eq "MSFT_NetIPAddress"
            } |
            Select-Object -First 1

        $route = $routeResult |
            Where-Object {
                $_.CimClass.CimClassName -eq "MSFT_NetRoute"
            } |
            Select-Object -First 1

        if ($sourceAddress -and $route) {
            Write-Info `
                -Name $Name `
                -Details "NIC=$($sourceAddress.InterfaceAlias), Source=$($sourceAddress.IPAddress), Prefix=$($route.DestinationPrefix), NextHop=$($route.NextHop)"
        }
        else {
            Write-Info `
                -Name $Name `
                -Details "A route adatok nem értelmezhetők."
        }
    }
    catch {
        Write-Info `
            -Name $Name `
            -Details "Nem lekérdezhető: $($_.Exception.Message)"
    }
}

Show-Route `
    -Name "Route -> DC01" `
    -RemoteIPAddress $DomainControllerIP

if ($sfcIPAddress) {
    Show-Route `
        -Name "Route -> SFC" `
        -RemoteIPAddress $sfcIPAddress
}


# ------------------------------------------------------------
# 8. Internet kontrollteszt
# ------------------------------------------------------------

Write-Section "8. INTERNET KONTROLL"

$internetPing = Test-Connection `
    -ComputerName $InternetTestIP `
    -Count 1 `
    -Quiet `
    -ErrorAction SilentlyContinue

Write-Info `
    -Name "Publikus IP elérés" `
    -Details "$InternetTestIP ICMP=$internetPing"


try {

    $publicDns = Resolve-DnsName `
        $InternetDnsTest `
		-Type A `
        -ErrorAction Stop |
        Where-Object {
            $_.IPAddress
        } |
        Select-Object -First 1

    Write-Info `
        -Name "Publikus DNS" `
        -Details "$InternetDnsTest -> $($publicDns.IPAddress)"
}
catch {

    Write-Info `
        -Name "Publikus DNS" `
        -Details "Sikertelen: $($_.Exception.Message)"
}


# ------------------------------------------------------------
# Összegzés
# ------------------------------------------------------------

Write-Section "HÁLÓZATI DIAGNOSZTIKA BEFEJEZVE"

Write-Host "Gép             : $env:COMPUTERNAME"
Write-Host "Interface       : $interfaceAlias"
Write-Host "IPv4            : $ipv4Address/$prefixLength"
Write-Host "Gateway         : $(if ($gateway) { $gateway } else { '<nincs>' })"
Write-Host "DNS             : $($dnsServers -join ', ')"
Write-Host "Idő             : $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Host ""
