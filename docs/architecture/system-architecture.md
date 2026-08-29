# Rendszerarchitektúra

## Áttekintés

A Pannon Manufacturing IT Support Lab egy fiktív gyártóvállalati környezetet modellez.

A labor célja tipikus L1/L2 IT Support feladatok gyakorlása Windows 11, Active Directory, DNS, DHCP, Group Policy, hálózati hibakeresés, Shop Floor alkalmazástámogatás és asset management területen.

A környezet Hyper-V virtualizációra épül, az SFC mock alkalmazás pedig WSL2 alatt Docker containerben fut.

---

## Logikai topológia

```text
                        Internet
                           |
                    Physical Host
                  Windows + Hyper-V
                           |
                  192.168.50.1/24
                           |
                     PANNON-LAB
                   Internal vSwitch
                           |
          +----------------+----------------+
          |                |                |
        DC01         WIN11-SHOP01     WIN11-SHOP02
   192.168.50.10         DHCP             DHCP
          |                                 |
   AD DS / DNS / DHCP                  Shop Floor user
          |                                 |
          +----------------+----------------+
                           |
                 sfc.pannon.local
                    192.168.50.1
                        :8080
                           |
                    Windows portproxy
                           |
                          WSL2
                     Ubuntu 24.04
                           |
                         Docker
                           |
                       pannon-sfc
```

---

## Hálózati címzés

| Komponens | Cím / tartomány | Funkció |
|---|---|---|
| PANNON-LAB hálózat | `192.168.50.0/24` | Belső laborhálózat |
| Hyper-V host / gateway | `192.168.50.1` | NAT gateway és SFC publikálási pont |
| DC01 | `192.168.50.10` | AD DS, DNS, DHCP |
| DHCP pool | `192.168.50.100-199` | Windows klienscímek |
| SFC DNS név | `sfc.pannon.local` | Shop Floor Control |
| SFC szolgáltatás | `192.168.50.1:8080` | Publikált HTTP szolgáltatás |

A kliensek elsődleges DNS szervere: `192.168.50.10`.

---

## Active Directory

Domain:

    pannon.local

NetBIOS név:

    PANNON

A domain controller:

    DC01

A szerver fő funkciói:

- Active Directory Domain Services
- DNS
- DHCP
- Group Policy kezelés
- felhasználó- és számítógép-objektumok kezelése
- security group alapú jogosultságkezelés

---

## Active Directory OU struktúra

```text
pannon.local
└── PANNON
    ├── Felhasznalok
    │   ├── IT
    │   ├── Iroda
    │   ├── Termeles
    │   └── Vezetoseg
    ├── Szamitogepek
    │   ├── IT
    │   ├── Iroda
    │   └── ShopFloor
    ├── Szerverek
    ├── Csoportok
    └── SzervizFiokok
```

---

## Security groupok

A labor csoportalapú jogosultságkezelést alkalmaz.

Példák:

- `GG_IT`
- `GG_LOCAL_ADMIN_IT`
- `GG_OFFICE`
- `GG_PRODUCTION`
- `GG_MANAGEMENT`
- `GG_SFC_USERS`

A hálózati és alkalmazás-hozzáférések lehetőség szerint security group membership alapján kerülnek kiosztásra.

---

## Windows 11 munkaállomások

A labor több Windows 11 Enterprise munkaállomást használ.

### WIN11-IT01

IT támogatási és adminisztrációs feladatokra szolgáló kliens.

### WIN11-SHOP01

Shop Floor kliens, amelyet több incidens reprodukciójához használtunk.

### WIN11-SHOP02

Az SR-001 során teljesen újonnan üzembe helyezett Shop Floor munkaállomás.

Főbb funkciók:

- DHCP-alapú hálózati konfiguráció
- `pannon.local` domain membership
- ShopFloor OU
- Group Policy alkalmazás
- normál domain user használat
- SFC webalkalmazás elérése
- asset management

---

## Group Policy

A Shop Floor munkaállomásokra célzott Group Policy biztosítja az SFC eléréséhez szükséges konfiguráció egy részét.

A `PANNON - ShopFloor Workstation Policy` többek között létrehozza a publikus desktop shortcutot:

    http://sfc.pannon.local:8080

Ez lehetővé teszi a központi konfigurációt anélkül, hogy minden munkaállomást manuálisan kellene beállítani.

---

## Shop Floor Control mock

Az SFC egy egyszerű, konténerizált mock alkalmazás, amely a gyártási üzleti alkalmazás támogatását modellezi.

Technológiák:

- Ubuntu 24.04 WSL2
- Docker Engine
- Docker Compose
- Python
- HTTP

Fontos endpointok:

| Endpoint | Funkció |
|---|---|
| `/` | Egyszerű SFC webes felület |
| `/health` | Szolgáltatás health check |
| `/api/status` | Alkalmazás státusz |
| `/api/error` | HTTP 500 hibainjektálás teszteléshez |

Normál állapotban:

- `/health` -> `ONLINE`
- `/api/status` -> `READY`

---

## SFC hálózati publikálás

A Docker alkalmazás WSL2 belső hálózatán fut.

A WSL2 IP-cím dinamikus lehet, ezért a Windows host egy portproxy szabállyal publikálja a szolgáltatást a PANNON-LAB hálózat felé.

Logikai útvonal:

```text
WIN11-SHOP02
      |
sfc.pannon.local
      |
192.168.50.1:8080
      |
Windows portproxy
      |
WSL2 dynamic IP:8080
      |
Docker pannon-sfc
```

A `pannon.local` DNS zónában az SFC A rekord:

    sfc.pannon.local -> 192.168.50.1

---

## PowerShell support tooling

A labor három saját PowerShell support eszközt tartalmaz.

### Get-WorkstationDiagnostics.ps1

Általános munkaállomás-, domain-, hálózati és SFC állapotellenőrzés.

### Get-NetworkDiagnostics.ps1

Részletes L1/L2 hálózati diagnosztika:

- adapter
- IPv4
- DHCP
- APIPA
- gateway
- DNS
- domain controller
- routing
- SFC TCP/HTTP
- internet kontroll

### Get-SystemInventory.ps1

Hardver-, Windows-, domain- és hálózati inventory adatokat gyűjt, opcionális CSV exporttal.

---

## Support modell

A labor hibakeresési gondolkodásmódja rétegenként halad:

```text
Felhasználó
    ↓
Windows munkaállomás
    ↓
Active Directory
    ↓
IP / DHCP / DNS / routing
    ↓
SFC szolgáltatás
    ↓
Alkalmazási réteg
    ↓
Eszkaláció, ha szükséges
```

A cél nem pusztán egy hiba megszüntetése, hanem annak bizonyítása, hogy melyik réteg hibás és mely komponensek működnek megfelelően.

---

## Virtualizációs megjegyzés

A labor korlátozott fizikai RAM-mal rendelkező hoston fut, ezért nem szükséges minden virtuális gépet egyszerre elindítani.

A tipikus tesztkonfiguráció:

- `DC01`
- egy Windows 11 kliens
- WSL2 / Docker SFC

Ez elegendő az incidensek és service requestek reprodukálásához.
