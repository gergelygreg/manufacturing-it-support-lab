# SR-001 – Új Shop Floor Windows 11 munkaállomás üzembe helyezése

## Összefoglaló

A feladat egy új Shop Floor Windows 11 munkaállomás teljes IT üzembe helyezése volt a Pannon Manufacturing laborban.

A folyamat lefedte a virtuális gép létrehozását, a Windows telepítését, a hálózati és domain konfigurációt, az Active Directory OU-ba helyezést, a Group Policy alkalmazását, az SFC hozzáférés ellenőrzését és az asset adatok rögzítését.

---

## Service Request adatok

| Mező | Érték |
|---|---|
| Request ID | SR-001 |
| Kategória | Workstation Deployment |
| Eszköz | `WIN11-SHOP02` |
| Felhasználó | `PANNON\kiss.bence` |
| Részleg | Termelés / Shop Floor |
| Asset ID | `PANNON-SF-002` |
| Cél | Új Shop Floor munkaállomás üzembe helyezése |
| Állapot | Teljesítve |

---

## Kiindulási igény

Új Windows 11 munkaállomás előkészítése volt szükséges egy termelési felhasználó számára.

A gépnek a vállalati tartomány tagjaként kellett működnie, a Shop Floor munkakörnyezethez szükséges Group Policy beállításokkal és SFC hozzáféréssel.

---

## Végrehajtott feladatok

### 1. Virtuális munkaállomás létrehozása

A `WIN11-SHOP02` Hyper-V Generation 2 virtuális gépként került létrehozásra.

Főbb paraméterek:

- 2 virtuális processzor
- dinamikus memória
- 64 GB dinamikus VHDX
- Secure Boot
- virtuális TPM
- `PANNON-LAB` virtuális hálózat

### 2. Windows 11 telepítése

A munkaállomásra Windows 11 Enterprise Evaluation került telepítésre.

A gép neve:

    WIN11-SHOP02

### 3. Hálózati konfiguráció ellenőrzése

A kliens DHCP-n keresztül kapott hálózati konfigurációt a DC01 szervertől.

Validált értékek:

- IPv4: `192.168.50.102/24`
- Default gateway: `192.168.50.1`
- DNS: `192.168.50.10`
- DHCP server: `192.168.50.10`

### 4. Domain csatlakoztatás

A munkaállomás csatlakozott a `pannon.local` Active Directory domainhez.

A secure channel ellenőrzése sikeres volt.

### 5. Active Directory OU elhelyezés

A számítógép objektuma a Shop Floor munkaállomások OU-jába került:

    OU=ShopFloor,OU=Szamitogepek,OU=PANNON,DC=pannon,DC=local

### 6. Group Policy alkalmazás

A `PANNON - ShopFloor Workstation Policy` Group Policy alkalmazásra került.

A policy a Shop Floor munkaállomásra telepítette az SFC eléréséhez szükséges publikus desktop shortcutot.

Shortcut cél:

    http://sfc.pannon.local:8080

### 7. Felhasználói és jogosultsági ellenőrzés

A `PANNON\kiss.bence` felhasználóval végrehajtott teszt során ellenőrzésre került:

- domain bejelentkezés;
- `GG_PRODUCTION` group membership;
- `GG_SFC_USERS` group membership;
- normál felhasználói jogosultság;
- helyi administrator jogosultság hiánya.

A felhasználó szándékosan nem rendelkezett helyi administrator jogosultsággal.

### 8. Shop Floor Control ellenőrzés

A munkaállomásról sikeresen elérhető volt:

- `sfc.pannon.local`;
- TCP 8080;
- `/health` endpoint: `ONLINE`;
- `/api/status` endpoint: `READY`;
- SFC webes felület.

### 9. Asset adatok rögzítése

A munkaállomás asset rekordja rögzítésre került.

Főbb adatok:

- Asset ID: `PANNON-SF-002`
- Hostname: `WIN11-SHOP02`
- Type: Shop Floor Workstation
- User: `kiss.bence`
- Department: Termelés
- Location: `LINE-02`
- Status: In Use

---

## Visszaellenőrzés

Az üzembe helyezés végén a következő ellenőrzések sikeresek voltak:

- Windows megfelelően működik;
- DHCP konfiguráció megfelelő;
- domain membership megfelelő;
- secure channel működik;
- megfelelő AD OU;
- Shop Floor GPO alkalmazva;
- SFC shortcut jelen van;
- SFC szolgáltatás elérhető;
- felhasználói jogosultsági modell megfelelő;
- asset adatok rögzítve.

---

## Support szempontból levont következtetés

Egy új munkaállomás üzembe helyezése nem csak az operációs rendszer telepítését jelenti.

A teljes folyamat része a hálózati konfiguráció, a domain integráció, a jogosultságkezelés, a Group Policy, az üzleti alkalmazások működésének validálása és az eszköznyilvántartás frissítése is.

A standardizált deployment folyamat csökkenti a konfigurációs eltéréseket és támogatja a későbbi L1/L2 hibakeresést.

---

## Eredmény

**SR-001 – Completed**

A `WIN11-SHOP02` Shop Floor munkaállomás teljes körűen üzembe helyezésre került, domainhez csatlakozott, megkapta a szükséges policy-kat és üzleti alkalmazás-hozzáférést, valamint az asset nyilvántartásba is bekerült.
