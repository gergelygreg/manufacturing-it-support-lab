# INC-002 – A Shop Floor munkaállomás nem kap DHCP címet

## Összefoglaló

A Shop Floor Windows 11 munkaállomás elveszítette a vállalati hálózati kapcsolatát, mert nem tudott érvényes IPv4 címet kérni a DHCP szervertől.

A kliens automatikusan APIPA címet kapott, ezért a default gateway, a belső DNS, a domain controller és az SFC szolgáltatás elérhetetlenné vált.

---

## Ticket adatok

| Mező | Érték |
|---|---|
| Incident ID | INC-002 |
| Kategória | Network / DHCP |
| Érintett munkaállomás | `WIN11-SHOP02` |
| Részleg | Termelés / Shop Floor |
| Hatás | Belső hálózati és SFC hozzáférés kiesése |
| Prioritás | Magas |
| Állapot | Lezárva |

---

## Felhasználói tünet

A munkaállomás nem tudta elérni a vállalati hálózati erőforrásokat és a Shop Floor Control szolgáltatást.

---

## Diagnosztika

Az Ethernet adapter működőképes és DHCP használatára volt konfigurálva, de nem kapott érvényes címet a vállalati DHCP tartományból.

A kliensoldali állapot:

- IPv4: `169.254.31.225/16`
- DHCP enabled: `True`
- Default gateway: nincs
- Érvényes vállalati DNS szerver: nincs
- DHCP válaszadó szerver: nem elérhető

A `169.254.0.0/16` tartományba eső cím APIPA állapotot jelez.

A `Get-NetworkDiagnostics.ps1` több kapcsolódó hibát is azonosított:

- APIPA cím
- nem megfelelő PANNON-LAB subnet
- hiányzó default gateway
- DHCP szerver elérési probléma
- sikertelen belső DNS feloldás
- elérhetetlen domain controller
- elérhetetlen SFC szolgáltatás

Az adapter ugyanakkor `Up` állapotban volt, így a hiba nem fizikai vagy virtuális hálózati adapter kiesésére utalt.

---

## Hiba oka

A `PANNON-LAB Clients` DHCP scope inaktív állapotba került.

A DHCP szolgáltatás maga futott, de az `192.168.50.0/24` scope nem osztott ki címeket.

Ez fontos különbség: egy futó DHCP Server service önmagában még nem bizonyítja, hogy a kliensek képesek lease-t kapni.

---

## Megoldás

A DHCP scope újra aktív állapotba került:

    Set-DhcpServerv4Scope -ScopeId 192.168.50.0 -State Active

A kliensen ezután új DHCP lease került kérésre:

    ipconfig /release
    ipconfig /renew

---

## Visszaellenőrzés

A `WIN11-SHOP02` ismét érvényes vállalati hálózati konfigurációt kapott:

- IPv4: `192.168.50.102/24`
- Default gateway: `192.168.50.1`
- DNS: `192.168.50.10`
- DHCP server: `192.168.50.10`

A domain controller és az SFC szolgáltatás ismét elérhetővé vált.

---

## Support szempontból levont következtetés

APIPA cím észlelése esetén a hibakeresés gyorsan DHCP irányba szűkíthető, de külön ellenőrizni kell az adapter állapotát, a DHCP klienskonfigurációt, a DHCP szolgáltatást, a scope állapotát és a hálózati kapcsolatot.

A diagnosztikai script segítségével az elsődleges hálózati hiba és annak következményei egyetlen futással elkülöníthetők.

---

## Eredmény

**INC-002 – Resolved**

A DHCP címosztás helyreállt, a kliens visszakapta a vállalati IPv4 konfigurációját, és a hálózati szolgáltatások ismét elérhetővé váltak.
