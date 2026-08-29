# INC-008 – SFC HTTP 500 alkalmazási hiba és eszkaláció

## Összefoglaló

A Shop Floor Control szolgáltatás hálózati szinten elérhető volt, azonban egy alkalmazási kérés HTTP 500 Internal Server Error választ adott.

A hibakeresés során igazolásra került, hogy a kliens hálózata, a DNS névfeloldás, a TCP kapcsolat és az SFC alapvető health/status végpontjai megfelelően működtek.

A probléma ezért az alkalmazási rétegre szűkült, és L1/L2 szinten megfelelő diagnosztikai információkkal eszkalálásra került.

---

## Ticket adatok

| Mező | Érték |
|---|---|
| Incident ID | INC-008 |
| Kategória | Application / HTTP 500 |
| Érintett szolgáltatás | Shop Floor Control |
| Érintett terület | Termelés / Shop Floor |
| Hatás | Egy alkalmazási funkció szerveroldali hibával meghiúsul |
| Prioritás | Magas |
| Eszkaláció | Application / Development support |
| Állapot | Lezárva |

---

## Felhasználói tünet

Az SFC szolgáltatás elérhető volt, de egy alkalmazási művelet végrehajtása szerveroldali hibával meghiúsult.

A kliens szempontjából az alkalmazás nem teljes kiesést, hanem funkcionális hibát mutatott.

---

## Diagnosztika

Az L1/L2 vizsgálat során az infrastruktúra rétegei külön ellenőrzésre kerültek.

A következő állapot volt megfigyelhető:

- kliens IPv4 konfiguráció: megfelelő;
- default gateway: elérhető;
- DNS: működik;
- `sfc.pannon.local` névfeloldás: sikeres;
- SFC TCP 8080: elérhető;
- `/health`: `ONLINE`;
- `/api/status`: `READY`;
- hibás alkalmazási kérés: HTTP 500.

A hiba reprodukciójához használt endpoint:

    http://sfc.pannon.local:8080/api/error

A válasz szerveroldali hibát jelzett:

    HTTP 500 Internal Server Error

Mivel ugyanazon szolgáltatás health és status végpontjai megfelelően válaszoltak, a teljes SFC szolgáltatás nem volt leállva.

---

## Hiba oka

A probléma az alkalmazási logika rétegében jelentkezett.

A laborban a HTTP 500 állapot kontrollált hibainjektálással került előidézésre az SFC mock alkalmazásban.

Az infrastruktúra és az operációs környezet megfelelően működött, ezért további hálózati, DNS- vagy kliensoldali beavatkozás nem volt indokolt.

---

## L1/L2 intézkedés

A support vizsgálat dokumentálta:

- az érintett endpointot;
- a HTTP státuszkódot;
- a hiba reprodukálhatóságát;
- az SFC health állapotát;
- az SFC application status állapotát;
- a kliens és hálózati kapcsolat működőképességét.

A probléma ezekkel az információkkal az alkalmazást támogató magasabb szintű csapat felé eszkalálható.

---

## Eszkaláció indoka

Az L1/L2 hatáskörben ellenőrizhető infrastruktúra-elemek megfelelően működtek.

A HTTP 500 kód szerveroldali alkalmazási hibát jelez, ezért a további root cause elemzéshez alkalmazáslogok, backend kód vagy fejlesztői szintű vizsgálat szükséges.

A support feladata ebben a pontban nem az alkalmazás forráskódjának módosítása, hanem a hiba megfelelő izolálása és reprodukálható eszkalációja.

---

## Megoldás

A laborban alkalmazott hibainjektálás megszüntetésre került, majd az SFC alkalmazás normál állapotban újraindult.

A hiba megszüntetése után az érintett endpoint ismét sikeres választ adott.

---

## Visszaellenőrzés

A helyreállítás után:

- `/health`: `ONLINE`;
- `/api/status`: `READY`;
- az alkalmazási kérés már nem adott HTTP 500 választ;
- a szolgáltatás a Shop Floor kliensről megfelelően elérhető volt.

---

## Support szempontból levont következtetés

A sikeres hibakezelés nem minden esetben azt jelenti, hogy az L1/L2 technikus közvetlenül kijavítja a hibát.

Ugyanilyen fontos annak meghatározása, hogy melyik réteg hibás, mely komponensek bizonyítottan működnek, és mikor szükséges az esetet megfelelő bizonyítékokkal továbbítani.

A HTTP státuszkód, a health check és a hálózati diagnosztika együttes használata jelentősen csökkenti a téves eszkalációk számát.

---

## Eredmény

**INC-008 – Resolved / Escalation validated**

Az alkalmazási hiba sikeresen izolálásra került, az infrastruktúra hibája kizárásra került, az eszkalációs folyamat validálva lett, majd a normál SFC működés helyreállt.
