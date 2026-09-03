# SR-003 – Microsoft 365 Word és Excel telepítési igény

## Összefoglaló

A `WIN11-IT01` munkaállomáson Microsoft Word és Microsoft Excel desktop alkalmazások használatára merült fel igény.

A kiinduló felmérés alapján:

- Microsoft Teams telepítve volt;
- Microsoft OneDrive felhasználói profil alapú telepítése rendelkezésre állt;
- Microsoft Office Hub telepítve volt;
- Microsoft Word desktop alkalmazás nem volt telepítve;
- Microsoft Excel desktop alkalmazás nem volt telepítve;
- Office Click-to-Run szolgáltatás és konfiguráció nem volt jelen.

A feladat ezért nem incidensként, hanem **Service Requestként** került kezelésre.

## Érintett rendszer

- Hostname: `WIN11-IT01`
- Operációs rendszer: Windows 11 Enterprise Evaluation
- Kérés típusa: Software deployment / Service Request
- Célalkalmazások: Microsoft Word, Microsoft Excel

## Kiinduló állapot

```text
ComputerName       : WIN11-IT01
WingetVersion      : v1.29.290
WordInstalled      : False
ExcelInstalled     : False
ClickToRunPresent  : False
OfficeHubInstalled : True
TeamsInstalled     : True
OneDriveInstalled  : True
```

## Deployment módszer

A `winget` elérhető volt, az Office Deployment Tool pedig Microsoft által kiadott Click-to-Run deployment eszközként került kiválasztásra.

Az ODT telepítése:

```powershell
winget install `
    --id Microsoft.OfficeDeploymentTool `
    --exact `
    --source winget `
    --accept-package-agreements `
    --accept-source-agreements
```

A telepített bináris digitális aláírása:

```text
Status : Valid
Signer : Microsoft Corporation
```

## Deployment konfiguráció

Repository fájl:

```text
configs/m365/configuration-word-excel.xml
```

A konfiguráció:

- 64 bites Office kliens;
- Current Channel;
- `O365ProPlusRetail`;
- `en-us` nyelv;
- Word és Excel telepítése;
- Access, Lync, OneDrive, OneNote, Outlook, PowerPoint, Publisher és Teams kizárása;
- automatikus frissítés engedélyezve;
- felhasználói interakció nélküli telepítés.

## Office source letöltése

```powershell
& "$env:ProgramFiles\OfficeDeploymentTool\setup.exe" `
    /download `
    "C:\ODT\configuration-word-excel.xml"
```

Eredmény:

```text
DownloadedFiles : 15
SourceSizeGB    : 3.74
FreeSpaceGB     : 24.08
```

## Deployment readiness

```text
ComputerName     : WIN11-IT01
ODTInstalled     : True
ODTSignature     : Valid
Configuration    : True
DownloadedFiles  : 15
SourceSizeGB     : 3.74
FreeSpaceGB      : 24.08
WordInstalled    : False
ExcelInstalled   : False
```

## Word és Excel telepítése

```powershell
& "$env:ProgramFiles\OfficeDeploymentTool\setup.exe" `
    /configure `
    "C:\ODT\configuration-word-excel.xml"
```

## Post-deployment validáció

```text
ComputerName      : WIN11-IT01
WordInstalled     : True
ExcelInstalled    : True
ClickToRunPresent : True
ClickToRunStatus  : Running
Product           : O365ProPlusRetail
OfficeVersion     : 16.0.20326.20132
Platform          : x64
```

A telepített binárisok:

```text
WINWORD.EXE  16.0.20326.20132
EXCEL.EXE    16.0.20326.20132
```

## Alkalmazásindítási smoke test

```text
WordLaunchTest  : Passed
ExcelLaunchTest : Passed
```

## Licencállapot ellenőrzése

A `vnextdiag.ps1` futtatásához csak az aktuális PowerShell folyamatra került ideiglenesen `Bypass` Execution Policy beállításra.

```powershell
Set-ExecutionPolicy `
    -Scope Process `
    -ExecutionPolicy Bypass `
    -Force
```

Diagnosztika:

```powershell
& "$env:ProgramFiles\Microsoft Office\root\Office16\vnextdiag.ps1" `
    -action list
```

Eredmény:

```text
========== vNext licenses found ==========
No licenses found.

========== Device licenses found ==========
No licenses found.
```

A diagnosztikai eszköz a vizsgálat időpontjában nem talált vNext vagy device licencet.

## Végső validáció

```text
ComputerName     : WIN11-IT01
WordInstalled    : True
ExcelInstalled   : True
WordLaunchTest   : Passed
ExcelLaunchTest  : Passed
ClickToRunStatus : Running
Product          : O365ProPlusRetail
OfficeVersion    : 16.0.20326.20132
Platform         : x64
VNextLicense     : No licenses found
DeviceLicense    : No licenses found
RequestStatus    : Deployment completed - licensing pending
```

## Eredmény

A Word és Excel technikai deploymentje sikeresen megtörtént.

A Service Request technikai deployment része elkészült, a végleges felhasználói használathoz szükséges licenc-hozzárendelés külön licensing/jogosultsági folyamatként kezelendő.

## Support tanulság

A szoftvertelepítés és a licencelés külön kezelendő.

```text
Service Request
    ↓
Software inventory
    ↓
Deployment módszer kiválasztása
    ↓
Telepítő hitelességének ellenőrzése
    ↓
Deployment konfiguráció
    ↓
Forrás letöltése
    ↓
Telepítés
    ↓
Post-deployment validáció
    ↓
Application smoke test
    ↓
Licencállapot ellenőrzése
    ↓
Licensing / entitlement további kezelése
```

## Kapcsolódó képernyőképek

![M365 Office predeployment](../../screenshots/09-m365-office-predeployment.png)

![M365 ODT deployment ready](../../screenshots/10-m365-odt-deployment-ready.png)

![M365 Office deployment success](../../screenshots/11-m365-office-deployment-success.png)

![M365 license not assigned](../../screenshots/12-m365-license-not-assigned.png)

![M365 service request validation](../../screenshots/13-m365-service-request-validation.png)
