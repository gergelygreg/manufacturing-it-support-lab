# INC-003 – Az SFC szolgáltatás DNS névvel nem érhető el

## Összefoglaló

A Shop Floor munkaállomás hálózati kapcsolata működött, de az SFC szolgáltatás a `sfc.pannon.local` név használatával nem volt elérhető.

A vizsgálat során kiderült, hogy maga az SFC szolgáltatás működött és IP-címen elérhető volt, azonban a hozzá tartozó DNS A rekord hiányzott.

---

## Ticket adatok

| Mező | Érték |
|---|---|
| Incident ID | INC-003 |
| Kategória | Network / DNS |
| Érintett munkaállomás | `WIN11-SHOP02` |
| Érintett szolgáltatás | Shop Floor Control |
| Hatás | Az SFC név alapú elérése sikertelen |
| Prioritás | Magas |
| Állapot | Lezárva |

---

## Felhasználói tünet

A Shop Floor Control szolgáltatás nem volt megnyitható a megszokott `http://sfc.pannon.local:8080` címen.

A munkaállomás egyéb hálózati funkciói ugyanakkor működtek.

---

## Diagnosztika

A kliens hálózati konfigurációja megfelelő volt:

- IPv4: `192.168.50.102/24`
- Default gateway: `192.168.50.1`
- DNS server: `192.168.50.10`
- DHCP server: `192.168.50.10`

A domain controller elérhető volt, és a DNS szolgáltatás TCP 53-as porton működött.

A `dc01.pannon.local` névfeloldása sikeres volt, viszont:

    Resolve-DnsName sfc.pannon.local

eredménye:

    DNS name does not exist

A szolgáltatás közvetlen IP-címen továbbra is elérhető volt:

    curl.exe http://192.168.50.1:8080/health

A válasz alapján az SFC állapota:

    status: ONLINE

Ez bizonyította, hogy nem az alkalmazás vagy a hálózati kapcsolat hibásodott meg, hanem a névfeloldás.

A `Get-NetworkDiagnostics.ps1` eredménye szintén ezt erősítette meg:

- adapter: OK
- IPv4 / DHCP: OK
- default gateway: OK
- PANNON DNS szerver: OK
- DC01 névfeloldás: OK
- SFC névfeloldás: HIBA
- DC01 TCP 53: OK
- SFC név alapú TCP 8080: HIBA
- SFC név alapú health check: HIBA

---

## Hiba oka

A `pannon.local` DNS zónából hiányzott az SFC szolgáltatáshoz tartozó A rekord:

    sfc.pannon.local -> 192.168.50.1

A DNS szerver és az infrastruktúra egyéb részei megfelelően működtek.

---

## Megoldás

Az SFC A rekord visszaállításra került a DC01 DNS szerverén:

    Add-DnsServerResourceRecordA `
        -ZoneName "pannon.local" `
        -Name "sfc" `
        -IPv4Address "192.168.50.1"

A kliensen a DNS cache ürítésre került:

    Clear-DnsClientCache

---

## Visszaellenőrzés

A rekord visszaállítása után:

- `sfc.pannon.local` ismét `192.168.50.1` címre oldódott fel;
- a TCP 8080 kapcsolat sikeres volt;
- az SFC `/health` endpoint `ONLINE` állapotot adott;
- a kliens forráscíme `192.168.50.102` volt.

---

## Support szempontból levont következtetés

Egy szolgáltatás elérési hibájánál külön kell választani az IP-szintű hálózati kapcsolatot, a DNS névfeloldást és magának az alkalmazásnak az állapotát.

Ha az alkalmazás IP-címen elérhető, de hostnévvel nem, akkor a hibakeresést DNS irányba célszerű tovább szűkíteni.

Ez megakadályozza a felesleges alkalmazás- vagy hálózati infrastruktúra beavatkozást.

---

## Eredmény

**INC-003 – Resolved**

A hiányzó DNS rekord visszaállításra került, a névfeloldás helyreállt, és az SFC szolgáltatás ismét elérhetővé vált a normál hostnév használatával.
