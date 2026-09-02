# INC-010 – OneDrive kliens automatikus indítási hiba

## Összefoglaló

A `WIN11-IT01` munkaállomáson a Microsoft OneDrive kliens nem futott,
és az aktuális felhasználó automatikus indítási konfigurációjából
hiányzott a OneDrive bejegyzés.

A vizsgálat során igazolható volt, hogy:

- a OneDrive kliens telepítve van;
- a `OneDrive.exe` bináris elérhető;
- a DNS-feloldás működik;
- a Microsoft bejelentkezési szolgáltatása TCP/443 porton elérhető;
- a probléma nem hálózati eredetű;
- a OneDrive folyamat nem futott;
- a felhasználói `Run` registry kulcsból hiányzott a OneDrive autostart bejegyzése.

## Érintett rendszer

- Hostname: `WIN11-IT01`
- Operációs rendszer: Windows 11 Enterprise Evaluation
- Alkalmazás: Microsoft OneDrive
- Telepítés típusa: felhasználói profil alapú
- Érintett konfiguráció: felhasználói autostart

OneDrive kliens elérési útja:

```text
C:\Users\Administrator\AppData\Local\Microsoft\OneDrive\OneDrive.exe
```

## Tünet

A OneDrive kliens nem futott az aktuális felhasználói munkamenetben.

## Kiinduló állapot

A Microsoft 365 klienskörnyezet felmérése során:

- Microsoft Teams telepítve volt;
- OneDrive felhasználói profil alapú telepítése rendelkezésre állt;
- Microsoft Word nem volt telepítve;
- Microsoft Excel nem volt telepítve.

A OneDrive bináris megléte:

```powershell
$oneDrivePath = "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe"

Get-Item $oneDrivePath
```

A OneDrive folyamat ellenőrzése:

```powershell
Get-Process OneDrive -ErrorAction SilentlyContinue
```

Az automatikus indítás ellenőrzése:

```powershell
Get-ItemProperty `
    "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run" `
    -ErrorAction SilentlyContinue |
    Select-Object OneDrive
```

A Microsoft szolgáltatások hálózati elérhetőségének ellenőrzése:

```powershell
Resolve-DnsName login.microsoftonline.com

Test-NetConnection `
    login.microsoftonline.com `
    -Port 443
```

## Kontrollált hibareprodukció

A OneDrive automatikus indítási bejegyzése eltávolításra került:

```powershell
$runKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"

Remove-ItemProperty `
    -Path $runKey `
    -Name OneDrive
```

Ezután a OneDrive folyamat leállításra került:

```powershell
Stop-Process `
    -Name OneDrive `
    -Force
```

## Diagnosztika

A reprodukált hibaállapotban:

```text
OneDriveBinary      : True
ProcessRunning      : False
AutostartConfigured : False
DNSResolution       : True
HTTPS443            : True
```

A diagnosztikai eredmény alapján:

- az alkalmazás binárisa rendelkezésre állt;
- a OneDrive folyamat nem futott;
- az autostart konfiguráció hiányzott;
- a DNS-feloldás megfelelően működött;
- a TCP/443 kapcsolat megfelelően működött.

A hálózati és DNS-probléma ezért kizárható volt.

## Root cause

A OneDrive automatikus indításához szükséges felhasználói
registry-bejegyzés hiányzott:

```text
HKCU\Software\Microsoft\Windows\CurrentVersion\Run
```

Ez kliensoldali, felhasználói konfigurációs problémát okozott.

## Megoldás

A OneDrive autostart konfiguráció visszaállítása:

```powershell
$oneDrivePath = "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe"
$runKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"

Set-ItemProperty `
    -Path $runKey `
    -Name OneDrive `
    -Value "`"$oneDrivePath`" /background"
```

A OneDrive kliens elindítása:

```powershell
Start-Process `
    -FilePath $oneDrivePath `
    -ArgumentList "/background"
```

## Retest

A javítás után:

```text
OneDriveBinary      : True
ProcessRunning      : True
AutostartConfigured : True
DNSResolution       : True
HTTPS443            : True
```

A OneDrive folyamat újra futott, az automatikus indítás
konfigurációja helyreállt, és a hálózati kapcsolat továbbra is
megfelelő volt.

## Eredmény

Az incidens sikeresen lezárható.

A vizsgálat során a hiba elkülönítésre került a hálózati
infrastruktúrától, és a problémát klienskonfigurációs szinten
sikerült azonosítani és helyreállítani.

## Support tanulság

Egy Microsoft 365 kliensprobléma esetén külön kell ellenőrizni:

1. az alkalmazás telepítettségét;
2. a kliensfolyamat állapotát;
3. a felhasználói konfigurációt;
4. a DNS-feloldást;
5. a szükséges hálózati portok elérhetőségét.

Ez lehetővé teszi annak meghatározását, hogy a probléma
kliens-, konfigurációs vagy hálózati eredetű.

## Kapcsolódó képernyőképek

### Microsoft 365 klienskörnyezet – baseline

![M365 client baseline](../../screenshots/06-m365-client-baseline.png)

### OneDrive – reprodukált hibaállapot

![OneDrive autostart incident](../../screenshots/07-onedrive-autostart-incident.png)

### OneDrive – sikeres helyreállítás

![OneDrive incident resolved](../../screenshots/08-onedrive-incident-resolved.png)
