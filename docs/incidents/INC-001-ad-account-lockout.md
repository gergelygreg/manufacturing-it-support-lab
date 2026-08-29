# INC-001 – Active Directory felhasználói fiók zárolva

## Összefoglaló

Egy termelési felhasználó nem tudott bejelentkezni a vállalati Windows környezetbe, mert az Active Directory felhasználói fiókja több sikertelen bejelentkezési kísérlet után zárolódott.

Az incidens egy tipikus L1/L2 IT Support folyamatot modellez: a felhasználói tünet ellenőrzése, az AD-fiók állapotának vizsgálata, a zárolás forrásának azonosítása, a hozzáférés helyreállítása és a visszaellenőrzés.

---

## Ticket adatok

| Mező | Érték |
|---|---|
| Incident ID | INC-001 |
| Kategória | Identity / Active Directory |
| Érintett felhasználó | `PANNON\kiss.bence` |
| Részleg | Termelés |
| Érintett munkaállomás | `WIN11-SHOP01` |
| Hatás | A felhasználó nem tudott bejelentkezni |
| Prioritás | Közepes |
| Állapot | Lezárva |

---

## Felhasználói tünet

A felhasználó nem tudott bejelentkezni a Shop Floor Windows munkaállomáson. A probléma több sikertelen bejelentkezési próbálkozás után jelentkezett.

---

## Diagnosztika

Az Active Directoryban ellenőrzésre került a felhasználói fiók állapota. A fiók zárolt állapotban volt.

A tartományi vezérlő Security eseménynaplójában azonosítható volt az account lockouthoz tartozó `Event ID 4740` esemény.

A zárolást kezdeményező munkaállomás: `WIN11-SHOP01`.

A laborban alkalmazott account lockout policy:

- Lockout threshold: 5 sikertelen próbálkozás
- Lockout duration: 15 perc
- Observation window: 15 perc

A diagnosztika alapján a probléma nem hálózati vagy munkaállomás-hibának, hanem Active Directory fiókzárolásnak bizonyult.

---

## Hiba oka

A felhasználói fiók öt sikertelen hitelesítési kísérlet után elérte a tartományban konfigurált account lockout küszöböt. Az Active Directory ezért automatikusan zárolta a fiókot.

---

## Megoldás

A felhasználói fiók zárolása az Active Directoryban feloldásra került.

Fiókállapot ellenőrzése:

    Get-ADUser -Identity "kiss.bence" -Properties LockedOut |
        Select-Object SamAccountName,Enabled,LockedOut

Fiók feloldása:

    Unlock-ADAccount -Identity "kiss.bence"

---

## Visszaellenőrzés

A feloldás után a felhasználói fiók aktív volt, a `LockedOut` állapot megszűnt, és a felhasználó ismét sikeresen be tudott jelentkezni.

---

## Support szempontból levont következtetés

Sikertelen Windows-bejelentkezés esetén az L1/L2 hibakeresés során érdemes külön ellenőrizni a felhasználói fiók engedélyezett állapotát, az account lockout állapotot, az AD eseménynaplót, a zárolást kezdeményező munkaállomást és az alkalmazott domain lockout policy-t.

Ez segít elkülöníteni az egyszerű hitelesítési hibát a munkaállomásról ismételten küldött hibás credentialtől vagy más identitáskezelési problémától.

---

## Eredmény

**INC-001 – Resolved**

A felhasználói hozzáférés helyreállt, a kiváltó ok azonosításra került, és az incidens sikeres visszaellenőrzéssel lezárult.
