# SR-002 – IT eszköz kiadás és asset nyilvántartás

## Összefoglaló

A feladat egy már üzembe helyezett Shop Floor munkaállomás hivatalos eszközkiadási folyamatának és asset nyilvántartásának dokumentálása volt.

A folyamat során a munkaállomás technikai adatai, vállalati asset azonosítója, hozzárendelt felhasználója, részlege, fizikai helye és átadási állapota egységes nyilvántartásba került.

---

## Service Request adatok

| Mező | Érték |
|---|---|
| Request ID | SR-002 |
| Kategória | Asset Management / Device Handover |
| Asset ID | `PANNON-SF-002` |
| Hostname | `WIN11-SHOP02` |
| Felhasználó | `PANNON\kiss.bence` |
| Részleg | Termelés |
| Helyszín | `LINE-02` |
| Művelet | Eszköz kiadása |
| Állapot | Teljesítve |

---

## Kiindulási igény

A Shop Floor munkaállomás technikai üzembe helyezése után az eszközt hozzá kellett rendelni a kijelölt felhasználóhoz, és az átadást nyilvántartásba kellett venni.

A cél egy egyszerű, auditálható asset lifecycle folyamat modellezése volt.

---

## Asset adatok ellenőrzése

A munkaállomás legfontosabb azonosító és rendszeradatai ellenőrzésre kerültek.

Rögzített adatok:

- Asset ID: `PANNON-SF-002`
- Hostname: `WIN11-SHOP02`
- Eszköztípus: Shop Floor Workstation
- Gyártó: Microsoft Corporation
- Modell: Virtual Machine
- Serial Number: `3395-3023-6376-8477-8527-1564-64`
- Operációs rendszer: Windows 11 Enterprise Evaluation
- Domain: `pannon.local`

Az adatok egy része a `Get-SystemInventory.ps1` PowerShell script segítségével automatikusan is lekérdezhető.

---

## Asset nyilvántartás

Az eszköz bekerült a központi labor asset inventory állományába.

A rekord főbb mezői:

- AssetID: `PANNON-SF-002`
- Hostname: `WIN11-SHOP02`
- Type: Shop Floor Workstation
- User: `kiss.bence`
- Department: Termelés
- Location: `LINE-02`
- Status: In Use

A nyilvántartás célja annak egyértelmű követhetősége, hogy mely eszköz mely felhasználónál, milyen státuszban és melyik területen található.

---

## Eszközátadás

Az eszközátadás külön handover rekordban is rögzítésre került.

A handover rekord tartalma:

- Request ID: `SR-002`
- Asset ID: `PANNON-SF-002`
- Hostname: `WIN11-SHOP02`
- User: `kiss.bence`
- Department: Termelés
- Location: `LINE-02`
- Action: Eszköz kiadása
- Condition: Működőképes
- Status: Átadva

---

## Konzisztencia ellenőrzés

Az asset inventory és az eszközátadási rekord összevetésre került.

Ellenőrzött mezők:

- Asset ID
- Hostname
- User
- Department
- Location

Az ellenőrzés során minden kulcsmező egyezett.

Ez csökkenti annak kockázatát, hogy az asset adatbázis és az eszközátadási dokumentáció eltérő információkat tartalmazzon.

---

## Visszaellenőrzés

Az SR lezárása előtt ellenőrzésre került, hogy:

- az eszköz megfelelő műszaki állapotban van;
- a munkaállomás üzembe helyezése befejeződött;
- az asset ID egyértelműen hozzárendelhető a géphez;
- a felhasználói hozzárendelés rögzítve van;
- a részleg és helyszín megfelelő;
- az inventory és handover rekord egymással konzisztens.

---

## Support szempontból levont következtetés

Az IT support munka nem ér véget az eszköz technikai konfigurálásával.

A pontos asset nyilvántartás támogatja a hibajegykezelést, az eszközcserét, a készletgazdálkodást, az auditálhatóságot és a teljes eszköz-életciklus követését.

A standardizált asset azonosító, felhasználói hozzárendelés és handover rekord különösen fontos olyan környezetben, ahol nagy számú irodai és Shop Floor munkaállomást kell támogatni.

---

## Eredmény

**SR-002 – Completed**

A `PANNON-SF-002` assethez tartozó munkaállomás kiadása dokumentálásra került, az asset inventory és a handover nyilvántartás egymással konzisztens, az eszköz státusza pedig `In Use / Átadva`.
