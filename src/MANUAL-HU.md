# GeoTagger – Lightroom Classic Plug-in

Automatikus IPTC helymeghatározó és nevezetesség-felismerő bővítmény Adobe Lightroom Classic-hoz. A képek GPS-koordinátái (és ha elérhető, az ExifTool segítségével kiolvasott kamera-irányadatok) alapján kitölti az ország, megye/tartomány, város, helyszín (`Sublocation`), képaláírás (`Caption`) és opcionálisan a kulcsszó mezőket.

## Főbb funkciók

* **Címfeloldás (Reverse Geocoding):** OpenStreetMap Nominatim API-val (ország, megye, város).
* **Nevezetesség-keresés (POI) – szabadon kombinálható források:**
  * **Google Places API (New):** ajánlott! Gyors, pontos, magyar nyelvű találatok (API-kulcs szükséges és csak korlátozottan ingyenes).
  * **Wikipédia Geosearch API:** gyors, ingyenes, kulcs nélküli keresés szócikkes látnivalókra.
  * **Overpass API (OSM):** részletes túra- és terepi pontok (források, kilátók, pihenők), több szerveres fallbackkel, ezzel együtt rendszeresen túlterhelt és lassú.
* **Irányérzékeny pontozás:** ExifTool-on keresztül kiolvassa a `GPSImgDirection` adatot, és a kamera látóirányában lévő nevezetességeket részesíti előnyben.
* **Helyi gyorsítótár (`cache.json`):** a már lekérdezett címeket, csempéket és nevezetességeket (`pois`) helyben eltárolja, minimalizálva a hálózati forgalmat és az API-költségeket. Üres találatoknál szűkebb (20 m) cache-távolságot használ, hogy arrébb sétálva újra próbálkozzon.
* **Futás előtti gyors ablak:** minden indításkor megmutatja a kijelölt képek számát, és engedi állítani a futási opciókat anélkül, hogy a fő Beállítások menübe kellene lépni.

## Telepítés és követelmények

1. Csomagold ki a [Releases](https://github.com/bunnyhu/LR-geotagger/releases) alól letöltött `zip fájlt` tetszőleges helyre a gépeden.
2. A Lightroom Classic-ban nyisd meg a **File > Plug-in Manager...** ablakot.
3. Kattints az **Add** gombra, és válaszd ki a `mappát` ahová kicsomagoltad a zip fájlt.
4. *(Ajánlott)* Telepítsd az **ExifTool**-t a kamera-irányadatok kiolvasásához. Ha a rendszer `PATH`-jában van, a plugin automatikusan megtalálja; ellenkező esetben a **Beállítások** ablakban tudod megadni az útvonalát. https://exiftool.org

## Használat

A **Library > Plug-in Extras** menüben két menüpont érhető el:
* **GeoTagger: helyek kitöltése...** – elindítja a feldolgozást a kijelölt képeken.
* **GeoTagger: beállítások...** – megnyitja az általános beállítások, a naplómegnyitás és a gyorsítótár-kezelés ablakát.

### Folyamat:
1. Jelölj ki egy vagy több GPS-adatokkal rendelkező képet a Lightroomban.
2. Indítsd el a bővítményt: **Library > Plug-in Extras > GeoTagger: helyek kitöltése...**
3. A megjelenő **futtatási beállítások** ablakban ellenőrizd a kijelölt képek számát, válaszd ki a kívánt opciókat, majd kattints az **Indítás** gombra.

## Futtatási beállítások részletesen

A futás előtti ablakban az alábbi paraméterek állíthatók (a plugin megjegyzi a legutóbbi értékeket):

| Beállítás | Leírás |
| :--- | :--- |
| **Helynevek nyelve** | (Alapérték: Magyar) Meghatározza, milyen nyelven kérdezze le és jelenítse meg a helyneveket (`Magyar` – Magyarországon magyar név, külföldön angol/helyi nevet használ, de az ország mindig magyarul; `Angol`; `Helyi nyelv`). |
| **Cache-távolság (m)** | (Alapérték: `150`) Ezen a távolságon belül a plugin újrahasznosítja a korábban már lekérdezett és helyben eltárolt cím- és nevezetesség-adatokat, új hálózati kérés nélkül. |
| **Nevezetesség keresése (Google Places)** | A Google Places API (New) segítségével keres kiemelt látnivalókat. Gyors és pontos, de saját API-kulcsot igényel. |
| **Nevezetesség keresése (Wikipédia)** | A Wikipédia Geosearch API-n keresztül keres szócikkes helyszíneket. Gyors, ingyenes, nem igényel kulcsot. |
| **Nevezetesség keresése (Overpass)** | Az OpenStreetMap Overpass szerverein keres részletesebb terepi pontokat (pl. forrás, kilátó, pihenőhely). Lassabb lehet, mint a másik két forrás. |
| **Kamera irányának használata** | (Alapérték: Be) Ha a kép EXIF-adatai között szerepel a kamera tájolása (`GPSImgDirection`), a plugin az adott látóirányban lévő nevezetességeket részesíti előnyben. |
| **Keresési sugár iránnyal (m)** | (Alapérték: `400`) Mekkora távolságon belül keressen nevezetességeket, ha a képhez tartozik irányadat. |
| **Keresési sugár irány nélkül (m)** | (Alapérték: `150`) Mekkora távolságon belül keressen nevezetességeket, ha nincs irányadat. Szűkebb érték, hogy ne kerüljenek be távoli, irreleváns helyszínek. |
| **Nevezetesség érzékelés minimuma**  | (Alapérték: `0.35`) Az elfogadási küszöbérték **Távoli** (alacsony szám, engedékeny) és **Közeli** (nagyobb szám, szigorú) között. A plugin minden jelöltet távolság, irányegyezés és fontosság alapján pontoz. Ha a legjobb találat sem éri el ezt az értéket, a helyszín (`Sublocation`) üresen marad. **Fontos:** alacsony érték (pl. `0.10`) beállítása esetén is **mindig a közeli találat részesül előnyben** — a csúszka csak azt határozza meg, mi az a legkisebb pontszám, amit akkor is elfogad a plugin, ha nincs közelebbi jobb helyszín. |
| **Kitöltött mezők felülírása** | Bekapcsolva teljesen újraépíti az összes érintett mezőt az aktuális futás eredménye alapján (ha nincs nevezetesség-találat, a régi `Title` és `Sublocation` értéket is törli). Kikapcsolva a már kitöltött mezőket kihagyja. |
| **A nevezetesség neve kulcsszóként is** | Ha talál nevezetességet, a nevét automatikusan hozzáadja a kép Lightroom-kulcsszavaihoz is. |
| **ISO országkód (pl. HU) beírása** | Bekapcsolva kitölti az IPTC `ISO Country Code` mezőt kétbetűs országkóddal (pl. `HU`, `AT`). |

### Általános beállítások

A **File > Plug-in Manager...** menüpont alatt a GeoTagger-t kiválasztva megtalálhatók a ritkán változó adatok és a karbantartási műveletek:

* **Kapcsolati e-mail:** a Nominatim és Overpass `User-Agent` fejlécébe kerül (illemszabály és stabilabb elérés miatt ajánlott kitölteni).
* **Google API-kulcs:** a Places API (New) kulcsa.
* **ExifTool útvonala:** üresen hagyva a plugin automatikusan megpróbálja megtalálni a rendszerben. Ha máshol van telepítve, a *Tallózás...* gombbal adható meg a fájl útvonala.
* **Napló írása:** bekapcsolva részletes futási naplót készít hibakereséshez (`geotagger.log` a `%APPDATA%\Adobe\Lightroom\GeoTagger\` mappában).
* **Napló megmutatása** *(gomb)*: megnyitja a `geotagger.log` fájl mappáját a fájlkezelőben.
* **Cache törlése** *(gomb)*: törli a helyi gyorsítótárat (`cache.json`), így a következő futáskor minden helyszín újra le lesz kérdezve a hálózatról.

## Google API-kulcs létrehozása és korlátozása

A **Google Places API (New)** használatához saját Google Cloud API-kulcsra van szükség. A plugin maximum **Pro** kategóriába eső mezőt kéri le (`FieldMask: places.displayName,places.location,places.types`), ami a Google 2025-től érvényes árazása szerint havi **5 000 ingyenes kérést** biztosít és a hónap első napján, magyar idő szerint 9 órakor nullázódik. [ellenőrizd!](https://developers.google.com/maps/billing-and-pricing/pricing#places-pricing)

### 1. Projekt és számlázás beállítása

1. Lépj be a [Google Cloud Console](https://console.cloud.google.com/) oldalra.
2. A felső sávban hozz létre egy új projektet (pl. `GeoTagger`).
3. Kapcsolj a projekthez egy számlázási fiókot (**Billing**). Ez a Google részéről kötelező az API aktiválásához, de az ingyenes kereten belül nem von le pénzt.

### 2. A szükséges API engedélyezése

1. A bal oldali menüben válaszd az **APIs & Services > Library** menüpontot.
2. Keresd meg és engedélyezd (**Enable**) a **Places API (New)** szolgáltatást.
   * *A GeoTagger jelenlegi verziójához kizárólag a **Places API (New)** szükséges; a többi térképes API-t (Routes, Maps SDK, Address Validation stb.) nem kell bekapcsolni.*

### 3. API-kulcs létrehozása és korlátozása (fontos!)

1. Menj az **APIs & Services > Credentials** menüpontra.
2. Kattints a **+ Create Credentials > API key** gombra, és másold ki a kapott kulcsot.
3. Kattints a kulcs nevére a szerkesztéséhez, és az **API restrictions** résznél válaszd a **Restrict key** opciót.
4. A legördülő listából jelöld be kizárólag a **Places API (New)** tételt (opcionálisan a *Geocoding API*-t, ha később használni szeretnéd), majd kattints a **Save** gombra.
5. Érdemes kvótakorlátot és figyelmeztetést beállítani, ha nem akarunk fizetni.

### 4. Kulcs megadása a Lightroomban

1. Nyisd meg a **Library > Plug-in Extras > GeoTagger: beállítások...** ablakot.
2. Illeszd be a kulcsot a **Google API-kulcs** mezőbe, majd kattints a **Mentés** gombra.

## Hibakeresés

* **Lassú futás:** az Overpass API szerverei időnként túlterheltek (HTTP 502 / timeout). Ha csak a **Google Places** vagy a **Wikipédia** opció van bekapcsolva, a feldolgozás általában másodpercek alatt lefut.
* **Napló megtekintése:** kapcsold be a **Napló írása** opciót a beállításokban, majd kattints a **Napló megmutatása** gombra (**Library > Plug-in Extras > GeoTagger: beállítások...**).

## Névjegy
* **Software architect:** Szabó Károly
* **Source Code & Download:** [https://github.com/bunnyhu/LR-geotagger](https://github.com/bunnyhu/LR-geotagger)
