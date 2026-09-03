# Gyártási IT Support Labor

**Windows 11 · Active Directory · DNS · DHCP · Group Policy · PowerShell · Hyper-V · Docker · Shop Floor Support**

Ez a repository egy saját építésű, fiktív gyártóvállalati IT infrastruktúra-labort mutat be, amely tipikus L1/L2 IT Support és IT technikusi feladatokat modellez.

A projekt célja nem pusztán egy működő homelab létrehozása, hanem valós supporthelyzetek reprodukálása, diagnosztizálása, dokumentálása és kontrollált helyreállítása.

> A `Pannon Manufacturing Kft.` teljes egészében fiktív szervezet. A repository nem tartalmaz valódi vállalati infrastruktúra-adatokat vagy hitelesítő adatokat.

---

## Projektcél

A labor egy gyártási környezet napi IT támogatását modellezi, ahol az IT Support feladata többek között:

- Windows 11 munkaállomások telepítése és karbantartása
- Active Directory felhasználók és számítógépek kezelése
- Group Policy alapú konfiguráció
- DHCP és DNS hibakeresés
- LAN connectivity vizsgálata
- jogosultsági problémák kezelése
- Microsoft 365 / Teams / OneDrive / Word / Excel kliensoldali támogatás és deployment
- Shop Floor Control alkalmazás támogatása
- PowerShell-alapú diagnosztika
- IT asset nyilvántartás
- ticket dokumentáció és eszkaláció

---

## Laborarchitektúra

```text
                         Internet
                            |
                     Windows Host
                       Hyper-V
                            |
                    192.168.50.1
                            |
                     PANNON-LAB
                    Internal vSwitch
                            |
          +-----------------+-----------------+
          |                 |                 |
        DC01          WIN11-SHOP01      WIN11-SHOP02
   192.168.50.10          DHCP               DHCP
          |                                    |
   AD DS / DNS / DHCP                    Shop Floor
          |                                    |
          +-----------------+------------------+
                            |
                   sfc.pannon.local
                    192.168.50.1:8080
                            |
                     Windows portproxy
                            |
                           WSL2
                      Ubuntu + Docker
                            |
                       PANNON-SFC
```

Részletes leírás: [Rendszerarchitektúra](docs/architecture/system-architecture.md)

---

## Fő komponensek

| Komponens | Funkció |
|---|---|
| `DC01` | Active Directory Domain Services, DNS, DHCP, Group Policy |
| `WIN11-IT01` | IT adminisztrációs Windows 11 kliens |
| `WIN11-SHOP01` | Shop Floor Windows 11 kliens |
| `WIN11-SHOP02` | Újonnan provisionált Shop Floor kliens |
| `pannon.local` | Active Directory domain |
| `PANNON-LAB` | `192.168.50.0/24` belső hálózat |
| `PANNON-SFC` | Dockerben futó Shop Floor Control mock alkalmazás |

---

## Active Directory és hálózat

A labor központi Windows Server komponense a `DC01`, amely az alábbi szolgáltatásokat biztosítja:

- Active Directory Domain Services
- DNS
- DHCP
- Group Policy
- security group alapú jogosultságkezelés

Fő hálózati paraméterek:

| Beállítás | Érték |
|---|---|
| Domain | `pannon.local` |
| Hálózat | `192.168.50.0/24` |
| Gateway | `192.168.50.1` |
| DC / DNS / DHCP | `192.168.50.10` |
| DHCP pool | `192.168.50.100-199` |
| SFC | `http://sfc.pannon.local:8080` |

---

## Shop Floor Control mock

A labor saját, egyszerű Shop Floor Control mock alkalmazást tartalmaz.

Technológia:

- Python
- Docker
- Docker Compose
- Ubuntu 24.04 WSL2
- HTTP API

Fontos endpointok:

| Endpoint | Funkció |
|---|---|
| `/` | Shop Floor webes felület |
| `/health` | Health check (`ONLINE`) |
| `/api/status` | Alkalmazásállapot (`READY`) |
| `/api/error` | Kontrollált HTTP 500 teszt |

Forrás: [`sfc-mock/`](sfc-mock/)

---

## PowerShell support eszközök

### Get-WorkstationDiagnostics.ps1

Általános munkaállomás-diagnosztika, amely többek között ellenőrzi a Windows-, domain-, hálózati és SFC állapotot.

[Script megnyitása](scripts/Get-WorkstationDiagnostics.ps1)

### Get-NetworkDiagnostics.ps1

L1/L2 hálózati hibakereső script. Ellenőrzi többek között:

- hálózati adapter
- IPv4 konfiguráció
- APIPA állapot
- DHCP
- default gateway
- DNS
- domain controller
- routing
- SFC TCP/HTTP kapcsolat
- internet kontroll

A scriptet egészséges állapotban, DHCP/APIPA hibánál és DNS hibánál is validáltam.

[Script megnyitása](scripts/Get-NetworkDiagnostics.ps1)

### Get-SystemInventory.ps1

Automatikusan összegyűjti egy Windows munkaállomás fő asset- és rendszeradatait, opcionális CSV exporttal.

Például:

```powershell
powershell.exe `
    -ExecutionPolicy Bypass `
    -File ".\Get-SystemInventory.ps1" `
    -AssetID "PANNON-SF-002" `
    -OutputPath ".\system-inventory.csv"
```

[Script megnyitása](scripts/Get-SystemInventory.ps1)

---

## Képernyőképek

Az alábbi képernyőképek a működő laborból és a végrehajtott support-/hibakeresési gyakorlatokból származnak.

### Shop Floor Control

A saját Docker-alapú SFC mock alkalmazás a Shop Floor Windows kliensről elérve:

<p align="center">
  <img src="screenshots/05-sfc-shop-floor-control.png" alt="Pannon Manufacturing Shop Floor Control" width="850">
</p>

### Munkaállomás- és hálózati diagnosztika

| Workstation diagnostics | Network / SFC diagnostics |
|---|---|
| <img src="screenshots/02-workstation-diagnostics.png" alt="Workstation diagnostics"> | <img src="screenshots/03-network-sfc-diagnostics.png" alt="Network and SFC diagnostics"> |

A saját PowerShell tooling többek között a domain tagságot, jogosultságot, IPv4/DNS konfigurációt, domain controllert és az SFC elérhetőségét ellenőrzi.

### Domain és DHCP hibakeresés

| Domain membership | DHCP / APIPA incident |
|---|---|
| <img src="screenshots/01-domain-membership.png" alt="Windows domain membership"> | <img src="screenshots/04-dhcp-apipa-incident.png" alt="DHCP APIPA incident"> |

A DHCP incidens során a kliens `169.254.x.x` APIPA címet kapott, amelyből a hibakeresés a DHCP infrastruktúra felé szűkült.

### Microsoft 365 kliens-support

| Kiinduló állapot | Reprodukált OneDrive hiba |
|---|---|
| <img src="screenshots/06-m365-client-baseline.png" alt="Microsoft 365 client baseline"> | <img src="screenshots/07-onedrive-autostart-incident.png" alt="OneDrive autostart incident"> |

**Sikeres helyreállítás**

<img src="screenshots/08-onedrive-incident-resolved.png" alt="OneDrive incident resolved">

A OneDrive incidens során a kliens telepítettsége, a folyamat állapota, az automatikus indítás konfigurációja, a DNS-feloldás és a TCP/443 elérhetőség külön került ellenőrzésre. A vizsgálat a hálózati hibát kizárta, és a problémát felhasználói szintű klienskonfigurációra szűkítette.

### Microsoft 365 Word / Excel deployment

| Telepítés előtti állapot | ODT deployment readiness |
|---|---|
| <img src="screenshots/09-m365-office-predeployment.png" alt="M365 Office predeployment"> | <img src="screenshots/10-m365-odt-deployment-ready.png" alt="M365 ODT deployment ready"> |

| Sikeres deployment | Licencállapot |
|---|---|
| <img src="screenshots/11-m365-office-deployment-success.png" alt="M365 Office deployment success"> | <img src="screenshots/12-m365-license-not-assigned.png" alt="M365 license diagnostic"> |

**Végső Service Request validáció**

<img src="screenshots/13-m365-service-request-validation.png" alt="M365 service request validation">

Az SR-003 során a Word és Excel telepítése Microsoft Office Deployment Tool használatával, XML-alapú konfigurációból történt. A deployment után külön ellenőrzésre került a Click-to-Run szolgáltatás, az alkalmazások verziója, a Word és Excel indíthatósága, valamint a licencállapot. A technikai telepítés sikeres volt, a licenc-hozzárendelés külön folyamatként maradt függőben.

---
## Incidenskezelési gyakorlatok

| ID | Incidens | Fő vizsgált terület |
|---|---|---|
| [INC-001](docs/incidents/INC-001-ad-account-lockout.md) | AD account lockout | Active Directory / Identity |
| [INC-002](docs/incidents/INC-002-dhcp-apipa.md) | DHCP kiesés / APIPA | DHCP / IPv4 |
| [INC-003](docs/incidents/INC-003-dns-sfc-resolution.md) | SFC DNS rekord hiány | DNS |
| [INC-004](docs/incidents/INC-004-sfc-container-stopped.md) | SFC nem elérhető | Docker / Application |
| [INC-007](docs/incidents/INC-007-network-share-authorization.md) | Hálózati share hozzáférés | AD Groups / Authorization |
| [INC-008](docs/incidents/INC-008-sfc-http-500-escalation.md) | HTTP 500 | Application / Escalation |
| [INC-009](docs/incidents/INC-009-teams-client-issue.md) | Teams klienshiba | Microsoft 365 / Appx |
| [INC-010](docs/incidents/INC-010-onedrive-autostart-client-issue.md) | OneDrive automatikus indítási hiba | Microsoft 365 / OneDrive / Client Configuration |

Az incidenseknél a cél nem csak a helyreállítás volt, hanem a hiba rétegenkénti izolálása:

```text
User
  ↓
Workstation
  ↓
AD
  ↓
Network / DHCP / DNS
  ↓
Application
  ↓
Escalation
```

---

## Service Request gyakorlatok

| ID | Feladat |
|---|---|
| [SR-001](docs/service-requests/SR-001-shop-floor-workstation-deployment.md) | Új Shop Floor Windows 11 munkaállomás teljes üzembe helyezése |
| [SR-002](docs/service-requests/SR-002-asset-handover.md) | IT eszköz kiadás és asset nyilvántartás |
| [SR-003](docs/service-requests/SR-003-m365-office-deployment.md) | Microsoft 365 Word és Excel kontrollált telepítése Office Deployment Tool használatával |

Az SR-001 lefedi a workstation lifecycle jelentős részét: Windows telepítés, hostname, DHCP, DNS, domain join, OU, GPO, RBAC, SFC teszt és asset regisztráció.

Az SR-003 egy vállalati szoftvertelepítési folyamatot modellez: software inventory, Office Deployment Tool ellenőrzés és telepítés, digitális aláírás validálás, XML-alapú deployment konfiguráció, Word/Excel telepítés, smoke test és külön licencállapot-ellenőrzés.

---

## Asset management

A projekt egyszerű CSV-alapú asset és handover nyilvántartást is tartalmaz.

- [`asset-inventory.csv`](assets/asset-inventory.csv)
- [`asset-handover.csv`](assets/asset-handover.csv)

Az asset rekordok és a `Get-SystemInventory.ps1` segítségével gyűjtött technikai adatok együtt használhatók workstation lifecycle és support feladatokhoz.

---

## Repository struktúra

```text
manufacturing-it-support-lab/
├── README.md
├── assets/
│   ├── asset-handover.csv
│   └── asset-inventory.csv
├── configs/
│   └── m365/
│       └── configuration-word-excel.xml
├── docs/
│   ├── architecture/
│   ├── incidents/
│   └── service-requests/
├── scripts/
│   ├── Get-NetworkDiagnostics.ps1
│   ├── Get-SystemInventory.ps1
│   └── Get-WorkstationDiagnostics.ps1
├── screenshots/
└── sfc-mock/
    ├── app.py
    ├── compose.yaml
    └── Dockerfile
```

---

## Gyakorolt technológiák és kompetenciák

**Windows / Microsoft**

Windows 11, Windows Server, Active Directory, DNS, DHCP, Group Policy, PowerShell, Microsoft Teams, OneDrive, Word, Excel, Office Deployment Tool, Click-to-Run, Appx, NTFS/share authorization.

**Hálózat**

IPv4, DHCP, DNS, APIPA, default gateway, TCP port troubleshooting, routing, ICMP, névfeloldás.

**Virtualizáció és container**

Hyper-V, WSL2, Ubuntu, Docker Engine, Docker Compose.

**IT Support**

L1/L2 troubleshooting, incident handling, service request teljesítés, root cause izolálás, eszkaláció, workstation deployment és asset management.

---

## Projekt eredménye

A laborban létrejött egy működő, reprodukálható gyártási IT Support környezet, amelyben a kliensoldali, identitáskezelési, hálózati és alkalmazási problémák egymástól elkülönítve vizsgálhatók.

A projekt hangsúlya a gyakorlati hibakeresési gondolkodáson van: nem csak azt vizsgálja, hogyan lehet egy problémát megszüntetni, hanem azt is, hogyan lehet bizonyítani a kiváltó okot, dokumentálni a beavatkozást és szükség esetén megfelelően eszkalálni.
