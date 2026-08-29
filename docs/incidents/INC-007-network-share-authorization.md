# INC-007 – A felhasználó nem fér hozzá a hálózati erőforráshoz

## Összefoglaló

Egy termelési felhasználó nem tudta elérni a számára szükséges hálózati megosztást, miközben a munkaállomás hálózati kapcsolata, a domain kapcsolat és maga a fájlszerver megfelelően működött.

A vizsgálat során a hiba jogosultsági problémára szűkült: a felhasználó nem rendelkezett a hálózati erőforráshoz szükséges Active Directory csoporttagsággal.

---

## Ticket adatok

| Mező | Érték |
|---|---|
| Incident ID | INC-007 |
| Kategória | Access / Authorization |
| Érintett felhasználó | `PANNON\szabo.peter` |
| Részleg | Termelés |
| Érintett erőforrás | `\\DC01\Production` |
| Hatás | A felhasználó nem fér hozzá a termelési hálózati megosztáshoz |
| Prioritás | Közepes |
| Állapot | Lezárva |

---

## Felhasználói tünet

A felhasználó a `\\DC01\Production` hálózati megosztás megnyitásakor hozzáférési hibát kapott.

A hálózat és a domain egyéb funkciói továbbra is működtek.

---

## Diagnosztika

A hibakeresés során ellenőrzésre került:

- a kliens IP-konfigurációja;
- a DC01 elérhetősége;
- a DNS névfeloldás;
- a hálózati megosztás létezése;
- a felhasználó Active Directory csoporttagsága.

A hálózati kapcsolat megfelelő volt, ezért a probléma nem DNS-, DHCP- vagy általános hálózati hibának bizonyult.

A `Production` megosztás hozzáférése a `GG_PRODUCTION` Active Directory csoporthoz volt kötve.

A felhasználó a hibás állapotban nem rendelkezett ezzel a szükséges csoporttagsággal.

Példa ellenőrzés:

    Get-ADPrincipalGroupMembership -Identity "szabo.peter" |
        Select-Object Name

---

## Hiba oka

A `PANNON\szabo.peter` felhasználó nem volt tagja a `GG_PRODUCTION` Active Directory security groupnak.

A hálózati erőforráshoz szükséges jogosultság csoportalapon került kiosztásra, ezért a hiányzó group membership hozzáférés-megtagadást eredményezett.

---

## Megoldás

A felhasználó visszakerült a szükséges Active Directory csoportba:

    Add-ADGroupMember `
        -Identity "GG_PRODUCTION" `
        -Members "szabo.peter"

A csoporttagság ezután ismét ellenőrzésre került.

---

## Visszaellenőrzés

A jogosultság helyreállítása után a felhasználó ismét sikeresen el tudta érni a `\\DC01\Production` hálózati erőforrást.

A hálózati infrastruktúrán, a fájlszerveren és a munkaállomáson további módosításra nem volt szükség.

---

## Support szempontból levont következtetés

Hálózati megosztás elérési problémánál fontos elkülöníteni a connectivity és az authorization hibákat.

Ha a szerver elérhető, a DNS működik és maga a megosztás is létezik, akkor a további vizsgálatot a felhasználói jogosultságok, security group membership, share permission és NTFS permission irányába célszerű folytatni.

A csoportalapú jogosultságkezelés egyszerűbbé és auditálhatóbbá teszi a hozzáférések kezelését, mint a közvetlen felhasználói jogosultságok kiosztása.

---

## Eredmény

**INC-007 – Resolved**

A szükséges Active Directory csoporttagság helyreállt, és a felhasználó ismét hozzáfért a termelési hálózati erőforráshoz.
