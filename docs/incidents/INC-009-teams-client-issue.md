# INC-009 – Microsoft Teams kliens nem indul megfelelően

## Összefoglaló

Egy irodai felhasználónál a Microsoft Teams kliens nem indult megfelelően, miközben a munkaállomás hálózati kapcsolata és a Microsoft szolgáltatások elérése működött.

A vizsgálat során kiderült, hogy a Teams alkalmazás gépszinten jelen volt, de a felhasználói profilhoz tartozó Appx regisztráció hiányzott.

---

## Ticket adatok

| Mező | Érték |
|---|---|
| Incident ID | INC-009 |
| Kategória | Client Application / Microsoft 365 |
| Érintett felhasználó | `PANNON\kovacs.anna` |
| Részleg | Iroda |
| Érintett alkalmazás | Microsoft Teams |
| Hatás | A felhasználó nem tudja elindítani a Teams klienst |
| Prioritás | Közepes |
| Állapot | Lezárva |

---

## Felhasználói tünet

A felhasználó nem tudta megfelelően elindítani a Microsoft Teams alkalmazást a Windows 11 munkaállomáson.

A Teams alkalmazáshoz tartozó felhasználói regisztráció nem működött megfelelően.

---

## Diagnosztika

A hibakeresés során először kizárásra kerültek az alapvető hálózati problémák.

Ellenőrzésre került:

- a munkaállomás hálózati kapcsolata;
- az internetelérés;
- a DNS működése;
- a Microsoft szolgáltatások elérhetősége;
- a Teams alkalmazás gépszintű jelenléte;
- a felhasználói Appx csomag regisztrációja.

A hálózat megfelelően működött, és a Teams csomag más felhasználói / gépszintű kontextusban elérhető volt.

A problémás felhasználói profilban azonban a Teams alkalmazás megfelelő Appx regisztrációja hiányzott.

---

## Hiba oka

A Microsoft Teams csomag a rendszerben jelen volt, de a `PANNON\kovacs.anna` felhasználói profiljához tartozó alkalmazásregisztráció hibás vagy hiányos állapotba került.

Ezért a probléma nem általános hálózati vagy gépszintű Microsoft 365 kiesésnek bizonyult.

---

## Megoldás

A Teams alkalmazás a felhasználói kontextusban újra regisztrálásra került.

A javítás normál felhasználói sessionben történt:

    Add-AppxPackage `
        -RegisterByFamilyName `
        -MainPackage "MSTeams_8wekyb3d8bbwe"

A javítás nem igényelt a teljes Windows rendszerre kiterjedő újratelepítést.

---

## Visszaellenőrzés

Az újraregisztrálás után a Teams kliens ismét elindult a felhasználói profilban.

A hálózati és domain kapcsolat továbbra is megfelelően működött, ezért további infrastruktúra-beavatkozásra nem volt szükség.

---

## Support szempontból levont következtetés

Microsoft 365 kliensalkalmazások hibáinál fontos elkülöníteni a hálózati, szolgáltatásoldali, gépszintű és felhasználói profilhoz kötődő hibákat.

Ha az internetkapcsolat és a szolgáltatás elérhető, valamint az alkalmazás gépszinten telepítve van, akkor a felhasználói Appx regisztráció vizsgálata indokolt lehet.

A célzott felhasználói javítás kisebb beavatkozás, mint az alkalmazás vagy az operációs rendszer teljes újratelepítése.

---

## Eredmény

**INC-009 – Resolved**

A Teams felhasználói alkalmazásregisztráció helyreállt, és a kliens ismét megfelelően elindult.
