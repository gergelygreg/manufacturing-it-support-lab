# INC-004 – Shop Floor Control szolgáltatás nem elérhető

## Összefoglaló

A Shop Floor felhasználók nem tudták elérni az SFC szolgáltatást, miközben a Windows kliens hálózati kapcsolata és DNS konfigurációja megfelelően működött.

A vizsgálat során a hiba az SFC alkalmazási rétegére szűkült. A Docker container leállt, ezért az alkalmazás nem hallgatott a TCP 8080-as porton.

---

## Ticket adatok

| Mező | Érték |
|---|---|
| Incident ID | INC-004 |
| Kategória | Application / Container |
| Érintett szolgáltatás | Shop Floor Control |
| Érintett terület | Termelés / Shop Floor |
| Hatás | Az SFC alkalmazás nem használható |
| Prioritás | Magas |
| Állapot | Lezárva |

---

## Felhasználói tünet

A felhasználók nem tudták megnyitni a Shop Floor Control szolgáltatást a megszokott `http://sfc.pannon.local:8080` címen.

---

## Diagnosztika

A kliens alapvető hálózati ellenőrzése alapján:

- a munkaállomás érvényes PANNON-LAB IPv4 címmel rendelkezett;
- a default gateway elérhető volt;
- a DNS működött;
- az `sfc.pannon.local` név megfelelő IP-címre oldódott fel.

Ennek ellenére az SFC TCP 8080-as portja és a `/health` endpoint nem volt elérhető.

Az alkalmazást futtató WSL2 / Docker környezetben ellenőrzésre került a container állapota.

A `pannon-sfc` container nem futott.

Példa ellenőrzés:

    docker ps -a

A container állapota leállt állapotot mutatott.

Az incidens reprodukciója során az alkalmazás kontrolláltan leállításra került:

    docker compose stop

Ezután sem a közvetlen WSL backend, sem a Windows portproxy-n keresztüli SFC elérés nem működött.

---

## Hiba oka

A Shop Floor Control alkalmazást futtató Docker container leállt.

A hálózati infrastruktúra működött, de az alkalmazási szolgáltatás nem futott, ezért nem volt folyamat, amely kiszolgálta volna a TCP 8080-as kéréseket.

A container diagnosztikája során `Exited` állapot volt látható. A tesztkörnyezetben a leállás kontrollált hibainjektálással történt.

---

## Megoldás

Az SFC Docker container újraindításra került.

Példa:

    docker compose start

vagy szükség esetén:

    docker compose up -d

Az állapot ezt követően ellenőrzésre került:

    docker ps

és:

    curl http://localhost:8080/health

---

## Visszaellenőrzés

A container újraindítása után:

- a `pannon-sfc` container futó állapotba került;
- a health check ismét sikeres lett;
- az SFC TCP 8080-as portja elérhetővé vált;
- a Shop Floor Windows kliens ismét el tudta érni az alkalmazást;
- a `/health` endpoint `ONLINE` állapotot adott.

---

## Support szempontból levont következtetés

Ha a kliens IP-, gateway- és DNS-konfigurációja megfelelő, de az alkalmazás portja nem érhető el, a hibakeresést az alkalmazási és szolgáltatási réteg felé kell továbbvinni.

A hálózati kapcsolat és az alkalmazás állapotának külön vizsgálata megakadályozza, hogy egy leállt backend szolgáltatást tévesen hálózati hibaként kezeljünk.

Container-alapú alkalmazás esetén fontos ellenőrzési pont a container állapota, az alkalmazás health endpointja és a publikált TCP port.

---

## Eredmény

**INC-004 – Resolved**

Az SFC container újraindításra került, az alkalmazás health checkje ismét sikeres lett, és a Shop Floor szolgáltatás helyreállt.
