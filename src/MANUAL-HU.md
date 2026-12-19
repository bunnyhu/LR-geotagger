# GeoTagger – Lightroom Classic Plug-in

Automatikus IPTC helymeghatározó és nevezetesség-felismerő bővítmény Adobe Lightroom Classic-hoz. A képek GPS-koordinátái (és ha elérhető, az ExifTool segítségével kiolvasott kamera-irányadatok) alapján kitölti az ország, országkód, megye/tartomány, város, helyszín (`Sublocation`), cím (`Title`), képaláírás (`Caption`) és opcionálisan a kulcsszó mezőket. A GPS nélküli képekre külön paranccsal kézzel megadott adatokat írhatsz be.

## Főbb funkciók

* **Címfeloldás (Reverse Geocoding):** OpenStreetMap Nominatim API-val (ország, megye, város).
* **Nevezetesség-keresés (POI) – szabadon kombinálható források:**
  * **Google Places API (New):** ajánlott! Gyors, pontos, magyar nyelvű találatok (API-kulcs szükséges és csak korlátozottan ingyenes).
  * **Wikipédia Geosearch API:** gyors, ingyenes, kulcs nélküli keresés szócikkes látnivalókra.
  * **Overpass API (OSM):** részletes túra- és terepi pontok (források, kilátók, pihenők), több szerveres fallbackkel, ezzel együtt rendszeresen túlterhelt és lassú.
* **Irányérzékeny pontozás:** ExifTool-on keresztül kiolvassa a `GPSImgDirection` adatot, és a kamera látóirányában lévő nevezetességeket részesíti előnyben.
* **Külön nyelv a helyneveknek és a nevezetességeknek:** a város/megye/ország és a nevezetesség neve eltérő nyelvű lehet (magyar, angol, helyi nyelv).
* **Title és Caption automatikusan:** ha talál nevezetességet, az lesz a `Title`, a `Caption` pedig `nevezetesség, város, ország` alakú (megye/tartomány nélkül).
* **Kézi kitöltés GPS nélküli képekre:** külön menüparancs, bejelölhető mezőkkel, országlistával és országkóddal.
* **Magyar és angol felület:** a kezelőfelület nyelve a Plug-in Managerben választható (alapérték: angol).
* **Helyi gyorsítótár (`cache.json`):** a már lekérdezett címeket, csempéket és nevezetességeket (`pois`) helyben eltárolja, minimalizálva a hálózati forgalmat és az API-költségeket. Üres találatoknál szűkebb (20 m) cache-távolságot használ, hogy arrébb sétálva újra próbálkozzon.
* **Futás előtti gyors ablak:** minden indításkor megmutatja a kijelölt képek számát, és engedi állítani a futási opciókat.
* **Google keret-nyilvántartás:** a plugin nyilvántartja a Google Places havi ingyenes keretéből elhasznált és hátralévő kéréseket, a tartalék alatt leállítja a Google keresést, és az összegzésben jelzi az állást.
* **Automatikus hibanapló:** minden figyelmeztetés és hiba bekerül a naplófájlba, kézi jelentés nélkül; a futás végi összegzés jelzi, ha volt ilyen.

## Telepítés és követelmények

1. Csomagold ki a [Releases](https://github.com/bunnyhu/LR-geotagger/releases) alól letöltött `zip fájlt` tetszőleges helyre a gépeden.
2. A Lightroom Classic-ban nyisd meg a **File > Plug-in Manager...** ablakot.
3. Kattints az **Add** gombra, és válaszd ki a `mappát` ahová kicsomagoltad a zip fájlt.
4. *(Ajánlott)* Telepítsd az **ExifTool**-t a kamera-irányadatok kiolvasásához. Ha a rendszer `PATH`-jában van, a plugin automatikusan megtalálja; ellenkező esetben a Plug-in Managerben tudod megadni az útvonalát. https://exiftool.org

## Használat

A **Library > Plug-in Extras** menüben két menüpont érhető el (a menüpontok neve angol):

* **GeoTagger: Write location data to selected photos** – a kijelölt, GPS-adattal rendelkező képekre a koordináták alapján kitölti a helyadatokat.
* **GeoTagger: Fill in location data manually (photos without GPS)** – a kijelölt, GPS nélküli képekre a te általad megadott adatokat írja be.

Az általános beállítások (felület nyelve, e-mail, API-kulcs, ExifTool, napló, cache) a **File > Plug-in Manager...** ablakban, a GeoTagger kiválasztása után érhetők el.

### Folyamat (GPS-ből)

1. Jelölj ki egy vagy több GPS-adatokkal rendelkező képet a Lightroomban.
2. Indítsd el: **Library > Plug-in Extras > GeoTagger: Write location data to selected photos**.
3. A megjelenő **futtatási beállítások** ablakban ellenőrizd a kijelölt képek számát, válaszd ki a kívánt opciókat, majd kattints az **Indítás** gombra.
4. A végén az összegző ablak megmutatja, mennyi kép készült el, mennyi nevezetesség és kulcsszó került be, mi lett kihagyva, és volt-e naplózott figyelmeztetés.

A GPS nélküli képeket ez a parancs kihagyja.

## Futtatási beállítások részletesen

A futás előtti ablakban az alábbi paraméterek állíthatók (a plugin megjegyzi a legutóbbi értékeket):

| Beállítás | Leírás |
| :--- | :--- |
| **Helynevek nyelve** | Az ország, megye és város nevének nyelve: `Magyar` (Magyarországon magyar név; külföldön az ország magyarul, a megye és a város angol/helyi névvel), `Angol` vagy `Helyi nyelv`. |
| **Nevezetességek nyelve** | A nevezetesség nevének nyelve, a helynevektől függetlenül: `Magyar` (Magyarországon magyar név; külföldön magyar név, ha van, különben angol), `Angol` vagy `Helyi nyelv` (az adott ország nyelve). |
| **Cache-távolság (m)** | (Alapérték: `150`) Ezen a távolságon belül a plugin újrahasznosítja a korábban már lekérdezett és helyben eltárolt cím- és nevezetesség-adatokat, új hálózati kérés nélkül. |
| **Nevezetesség keresése (Google Places)** | A Google Places API (New) segítségével keres kiemelt látnivalókat. Gyors és pontos, de saját API-kulcsot igényel. |
| **Nevezetesség keresése (Wikipédia)** | A Wikipédia Geosearch API-n keresztül keres szócikkes helyszíneket. Gyors, ingyenes, nem igényel kulcsot. Külföldön az adott ország nyelvű Wikipédiát is használja. |
| **Nevezetesség keresése (Overpass)** | Az OpenStreetMap Overpass szerverein keres részletesebb terepi pontokat (pl. forrás, kilátó, pihenőhely). Lassabb lehet, mint a másik két forrás. |
| **Kamera irányának használata** | (Alapérték: Be) Ha a kép EXIF-adatai között szerepel a kamera tájolása (`GPSImgDirection`), a plugin az adott látóirányban lévő nevezetességeket részesíti előnyben. |
| **Keresési sugár iránnyal (m)** | (Alapérték: `400`) Mekkora távolságon belül keressen nevezetességeket, ha a képhez tartozik irányadat. |
| **Keresési sugár irány nélkül (m)** | (Alapérték: `150`) Mekkora távolságon belül keressen nevezetességeket, ha nincs irányadat. Szűkebb érték, hogy ne kerüljenek be távoli, irreleváns helyszínek. |
| **Nevezetesség érzékelés minimuma** | (Alapérték: `0.35`) Az elfogadási küszöbérték **Távoli** (alacsony szám, engedékeny) és **Közeli** (nagyobb szám, szigorú) között. A plugin minden jelöltet távolság, irányegyezés és fontosság alapján pontoz. Ha a legjobb találat sem éri el ezt az értéket, a helyszín (`Sublocation`) üresen marad. **Fontos:** alacsony érték (pl. `0.10`) esetén is **mindig a közeli találat részesül előnyben** – a csúszka csak azt határozza meg, mi az a legkisebb pontszám, amit akkor is elfogad a plugin, ha nincs közelebbi jobb helyszín. |
| **Kitöltött mezők felülírása** | Bekapcsolva teljesen újraépíti az összes érintett mezőt az aktuális futás eredménye alapján (ha nincs nevezetesség-találat, a régi `Title` és `Sublocation` értéket is törli). Kikapcsolva a már kitöltött mezőket kihagyja. |
| **A nevezetesség neve kulcsszóként is** | Ha talál nevezetességet, a nevét hozzáadja a kép Lightroom-kulcsszavaihoz is. A kulcsszót a plugin írás után ellenőrzi, és ha valahol mégsem került fel, jelzi az összegzésben és a naplóban. |
| **ISO országkód (pl. HU) beírása** | Bekapcsolva kitölti az IPTC `ISO Country Code` mezőt kétbetűs országkóddal (pl. `HU`, `AT`). |

### Mely mezők íródnak?

| Mező | Tartalom |
| :--- | :--- |
| `Country` | Az ország neve a Helynevek nyelve szerint |
| `ISO Country Code` | Kétbetűs országkód (ha be van kapcsolva) |
| `State/Province` | Megye / tartomány |
| `City` | Város / település |
| `Sublocation` | A talált nevezetesség neve |
| `Title` | A talált nevezetesség neve (ha van) |
| `Caption` | `nevezetesség, város, ország` (nevezetesség nélkül: `város, ország`; megye nincs benne) |
| Kulcsszó | A nevezetesség neve (ha be van kapcsolva) |

## Kézi kitöltés GPS nélküli képekre

Ha a képeknek nincs GPS-adata (például régi vagy GPS nélküli géppel készültek), a helyadatokat kézzel is beírhatod.

1. Jelöld ki a képeket (lehet vegyesen GPS-es és GPS nélküli is, a plugin csak a GPS nélkülieket érinti).
2. **Library > Plug-in Extras > GeoTagger: Fill in location data manually (photos without GPS)**.
3. A megjelenő ablak felül megmutatja, hány GPS nélküli kép van a kijelöltek között.
4. Minden mező mellett jelölőnégyzet van. **Csak az a mező íródik be, amely be van jelölve, és nem üres.** A GPS-szel rendelkező képekhez a parancs nem nyúl.

| Mező | Megjegyzés |
| :--- | :--- |
| **Látványosság** | Ez lesz a `Sublocation` és a `Title`; opcionálisan kulcsszó is. |
| **Térség / megye** | `State/Province`. |
| **Város** | `City`. |
| **Ország** | Legördülő lista, de be is írható. A lista a **Helynevek nyelve** szerinti (magyar vagy angol; „helyi nyelv” esetén angol). |
| **Országkód** | Kétbetűs ISO-kód (pl. `HU`). |
| **Kulcsszó** | A látványosság neve kulcsszóként is. |
| **Kitöltött mezők felülírása** | Kikapcsolva a már kitöltött mezők megmaradnak; bekapcsolva a megadott értékek felülírják őket. |

### Ország és országkód összekapcsolása

* Ha az országot a listából választod, vagy beírod a nevét (magyarul és angolul is felismeri, kis- és nagybetű mindegy), az **országkód automatikusan kitöltődik**, és mindkét jelölőnégyzet bekapcsol.
* Ha csak az országkódot írod be (pl. `at`), és az ország mező üres, az **ország neve kitöltődik** az aktuális listanyelven. Ha az ország már ki van töltve, a plugin nem írja át.
* Az országkódot a plugin nagybetűsre alakítja. Érvénytelen kód (nem két betű, vagy ismeretlen ISO-kód) esetén hibaüzenetet kapsz, és semmi nem íródik be.
* A Caption a teljes országnevet használja, az országkódot nem.

### Caption a kézi kitöltésnél

A `Caption` a látványosságból, a városból és az országból áll, ugyanúgy, mint a GPS-es úton. Ahol a mezőt nem írod felül, ott a képen már meglévő érték kerül bele, így a Caption nem mond ellent a többi mezőnek. Ha sem látványosságot, sem várost, sem országnevet nem adtál meg, a Caption nem készül el (az országkód önmagában nem hozza létre).

A plugin megjegyzi a legutóbb megadott értékeket.

## Általános beállítások (Plug-in Manager)

A **File > Plug-in Manager...** menüpont alatt a GeoTagger-t kiválasztva megtalálhatók a ritkán változó adatok és a karbantartási műveletek:

* **Felület nyelve / Interface language:** `English` (alapérték) vagy `Magyar`. A menüpontok neve mindig angol marad.
* **Kapcsolati e-mail:** a Nominatim és Overpass `User-Agent` fejlécébe kerül (illemszabály és stabilabb elérés miatt ajánlott kitölteni).
* **Google API-kulcs:** a Places API (New) kulcsa. A kulcs csak a Lightroom beállításai között tárolódik, a napló nem tartalmazza.
* **ExifTool útvonala:** üresen hagyva a plugin automatikusan megpróbálja megtalálni a rendszerben. Ha máshol van telepítve, a *Tallózás...* gombbal adható meg a fájl útvonala.
* **Napló írása:** bekapcsolva részletes futási naplót is készít hibakereséshez. A figyelmeztetések és hibák bekapcsolás nélkül is mindig bekerülnek a naplóba (`geotagger.log` a `%APPDATA%\Adobe\Lightroom\GeoTagger\` mappában).
* **Napló megmutatása** *(gomb)*: megnyitja a `geotagger.log` fájl mappáját a fájlkezelőben.
* **Cache törlése** *(gomb)*: törli a helyi gyorsítótárat (`cache.json`), így a következő futáskor minden helyszín újra le lesz kérdezve a hálózatról.

> **Frissítés után a cache-ről:** ha egy új verzió a cache tartalmát módosítja, a plugin a régi címeket és nevezetességeket magától eldobja. Ez független a plugin verziószámától, ezért általában nem kell kézzel törölni. Ha mégis elavult (például rossz nyelvű) névvel találkozol, a **Cache törlése** gomb megoldja.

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

### Kérésszám-nyilvántartás (keret)

A plugin számolja, hány Google kérést használtál el a hónapból, és ebből a havi keretből kiszámolja a hátralévőt. Minden elküldött, sikeres (HTTP 200) kérés eggyel növeli a számlálót; a cache-ből kiszolgált találat nem számít, a hibás válasz sem.

* **Hátralévő kérések:** a futtatási ablakban a Google opció alatt látható, a futás végi összegzésben pedig az adott futás kérései és a hátralévő mennyiség is szerepel.
* **Automatikus visszaállás:** a hónap első napján (a Google számlázási időszakával egyezően, kb. magyar idő szerint 9:00) a számláló nullázódik.
* **Leállás:** ha a hátralévő mennyiség eléri a *tartalékot* (alapérték: 10), a Google keresés az adott futás hátralévő részére leáll, a többi forrás (Wikipédia, Overpass) tovább dolgozik, és az összegzés jelzi. Következő futásnál is tiltva marad, amíg a keret nem nő (hónapváltás vagy kézi átírás).
* **Figyelmeztetés:** a *figyelmeztetési küszöb* (alapérték: 250) alatt az összegzés külön sorban jelzi, hogy fogy a keret.
* **Beállítások (Plug-in Manager):** havi ingyenes keret (alapérték: 5 000), **eddig elhasznált kérések** (ide a Google oldalán, a Google Cloud konzolban látható aktuális értéket írd be: *APIs & Services > Places API (New) > Metrics*), tartalék, figyelmeztetési küszöb. A hátralévő mennyiséget a plugin számolja.
* **Fontos:** a számláló becslés, csak a saját kéréseidet számolja. Ha a kulcsot más programban is használod, vagy a Google számlázási időszaka eltér, igazítsd kézzel az elhasznált értéket. A Google tényleges számlázása mindig mérvadó.

### 4. Kulcs megadása a Lightroomban

1. Nyisd meg a **File > Plug-in Manager...** ablakot, és válaszd ki a GeoTagger-t.
2. Illeszd be a kulcsot a **Google API-kulcs** mezőbe.

## Tudnivalók

* **Las Vegas és „Paradise”:** a Las Vegas Strip nagy része jogilag nem Las Vegas városban, hanem a Paradise nevű, önkormányzat nélküli településen fekszik. A térképadatok ezt követik, ezért a város mezőben a kép pontos helyétől függően néha Paradise szerepelhet. Hasonló eltérések más nagyvárosok külső kerületeinél is előfordulhatnak.
* **Régiónév hiánya:** egyes országokban a térség a címadatban eltérő néven szerepel (például Magyarországon a megye `county` mezőben); a plugin több mezőt is megvizsgál.
* **Adatforrások:** az OpenStreetMap, a Wikipédia és a Google használati feltételei és kérésszám-korlátai érvényesek. A Nominatim felé a plugin másodpercenként legfeljebb egy kérést küld.

## Hibakeresés

* **Lassú futás:** az Overpass API szerverei időnként túlterheltek (HTTP 502 / timeout). Ha csak a **Google Places** vagy a **Wikipédia** opció van bekapcsolva, a feldolgozás általában másodpercek alatt lefut.
* **Naplófájl:** a figyelmeztetések és hibák mindig a naplóba kerülnek. Részletes naplóhoz kapcsold be a **Napló írása** opciót a Plug-in Managerben, majd kattints a **Napló megmutatása** gombra.
* **Nincs irányadat:** ellenőrizd, hogy az ExifTool telepítve van-e, és az útvonala helyes-e. A napló diagnosztikai sorai megmutatják, mit talált a plugin.
* **Nem jelenik meg kulcsszó:** az összegző ablak jelzi, ha egy kulcsszó az írás után nem található a képen; a részletek a naplóban vannak.
* **Rossz nyelvű név:** a korábbi futásból megmaradt cache okozhatja; töröld a cache-t.

## Névjegy

* **Software architect:** Szabó Károly
* **Source Code & Download:** [https://github.com/bunnyhu/LR-geotagger](https://github.com/bunnyhu/LR-geotagger)
