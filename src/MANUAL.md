# GeoTagger – Lightroom Classic Plug-in

An automatic IPTC location and landmark plug-in for Adobe Lightroom Classic. Based on the photos' GPS coordinates (and, when available, the camera direction read with ExifTool), it fills in Country, ISO Country Code, State/Province, City, Sublocation, Title, Caption and optionally keywords. For photos without GPS, a separate command lets you enter the data manually.

## Key features

* **Reverse geocoding:** with the OpenStreetMap Nominatim API (country, region, city).
* **Landmark (POI) search – freely combinable sources:**
  * **Google Places API (New):** recommended! Fast, accurate results with localized names (needs an API key; free only within limits).
  * **Wikipedia Geosearch API:** fast, free, key-less search for landmarks that have an article.
  * **Overpass API (OSM):** detailed hiking and field points (springs, lookouts, rest areas), with multi-server fallback; also regularly overloaded and slow.
* **Direction-aware scoring:** reads `GPSImgDirection` through ExifTool and prefers landmarks in the camera's viewing direction.
* **Separate languages for place names and landmarks:** city/region/country and the landmark name can use different languages (Hungarian, English, local language).
* **Title and Caption written automatically:** if a landmark is found it becomes the `Title`, and the `Caption` is `landmark, city, country` (without state/region).
* **Manual fill for photos without GPS:** a separate menu command with checkable fields, a country list and a country code.
* **English and Hungarian UI:** the interface language is chosen in the Plug-in Manager (default: English).
* **Local cache (`cache.json`):** stores previously looked-up addresses, tiles and landmarks (`pois`) locally, minimizing network traffic and API costs. For empty results it uses a tighter cache distance (20 m), so walking a bit further triggers a new attempt.
* **Quick pre-run dialog:** every run shows the number of selected photos and lets you adjust the run options.
* **Google quota tracking:** the plug-in tracks the used and remaining requests of the monthly Google Places free quota, stops the Google search below a reserve, and reports the status in the summary.
* **Automatic error log:** every warning and error goes into the log file without manual reporting; the summary at the end tells you if any occurred.

## Installation and requirements

1. Unzip the `zip file` downloaded from [Releases](https://github.com/bunnyhu/LR-geotagger/releases) to any location on your computer.
2. In Lightroom Classic open **File > Plug-in Manager...**.
3. Click **Add** and select the `folder` where you extracted the zip.
4. *(Recommended)* Install **ExifTool** to read camera direction data. If it is on the system `PATH`, the plug-in finds it automatically; otherwise set its path in the Plug-in Manager. https://exiftool.org

## Usage

Two entries are available in the **Library > Plug-in Extras** menu:

* **GeoTagger: Write location data to selected photos** – fills in location data from the coordinates of the selected photos that have GPS data.
* **GeoTagger: Fill in location data manually (photos without GPS)** – writes the data you provide to the selected photos that have no GPS data.

General settings (interface language, e-mail, API key, ExifTool, log, cache) are in **File > Plug-in Manager...** after selecting GeoTagger.

### Workflow (from GPS)

1. Select one or more photos with GPS data in Lightroom.
2. Start **Library > Plug-in Extras > GeoTagger: Write location data to selected photos**.
3. In the **run settings** dialog check the number of selected photos, choose the options you want and click **Start**.
4. At the end, the summary dialog shows how many photos were done, how many landmarks and keywords were added, what was skipped, and whether warnings were logged.

Photos without GPS are skipped by this command.

## Run settings in detail

These parameters can be set in the pre-run dialog (the plug-in remembers the last values):

| Setting | Description |
| :--- | :--- |
| **Place name language** | Language of country, region and city names: `Hungarian` (Hungarian names in Hungary; abroad the country in Hungarian, region and city in English/local), `English` or `Local language`. |
| **Attraction name language** | Language of the landmark name, independent of the place names: `Hungarian` (Hungarian name in Hungary; abroad the Hungarian name if one exists, otherwise English), `English` or `Local language` (the language of that country). |
| **Cache distance (m)** | (Default: `150`) Within this distance the plug-in reuses previously looked-up, locally stored address and landmark data without any new network request. |
| **Landmark search (Google Places)** | Searches prominent attractions through the Google Places API (New). Fast and accurate, but needs your own API key. |
| **Landmark search (Wikipedia)** | Searches places with articles through the Wikipedia Geosearch API. Fast, free, no key. Abroad it also uses the Wikipedia of that country's language. |
| **Landmark search (Overpass)** | Searches more detailed field points (e.g. spring, lookout, rest area) on the OpenStreetMap Overpass servers. May be slower than the other two sources. |
| **Use camera direction** | (Default: On) If the photo's EXIF data contains the camera heading (`GPSImgDirection`), the plug-in prefers landmarks in that viewing direction. |
| **Search radius with direction (m)** | (Default: `400`) How far to look for landmarks when the photo has direction data. |
| **Search radius without direction (m)** | (Default: `150`) How far to look for landmarks when there is no direction data. A tighter value, so distant, irrelevant places are not picked. |
| **Minimum landmark score** | (Default: `0.35`) The acceptance threshold between **Far** (low number, permissive) and **Near** (higher number, strict). The plug-in scores each candidate by distance, direction match and importance. If even the best candidate does not reach the value, `Sublocation` stays empty. **Important:** even with a low value (e.g. `0.10`) **the nearby candidate is always preferred**; the slider only defines the lowest score the plug-in still accepts when no closer, better place exists. |
| **Overwrite filled fields** | When on, it rebuilds all affected fields from the current run (if no landmark is found, the old `Title` and `Sublocation` are cleared too). When off, already filled fields are skipped. |
| **Add the landmark name as a keyword** | If a landmark is found, its name is also added to the photo's Lightroom keywords. The plug-in verifies the keyword after writing and reports in the summary and the log if one did not end up on a photo. |
| **Write ISO country code (e.g. HU)** | When on, fills the IPTC `ISO Country Code` field with a two-letter code (e.g. `HU`, `AT`). |

### Which fields are written?

| Field | Content |
| :--- | :--- |
| `Country` | Country name in the Place name language |
| `ISO Country Code` | Two-letter country code (if enabled) |
| `State/Province` | Region / state |
| `City` | City / town |
| `Sublocation` | Name of the landmark found |
| `Title` | Name of the landmark found (if any) |
| `Caption` | `landmark, city, country` (without a landmark: `city, country`; no region) |
| Keyword | Landmark name (if enabled) |

## Manual fill for photos without GPS

If photos have no GPS data (for example, they were shot with an older camera or one without GPS), you can enter the location data by hand.

1. Select the photos (a mix of GPS and non-GPS photos is fine; the plug-in only touches those without GPS).
2. **Library > Plug-in Extras > GeoTagger: Fill in location data manually (photos without GPS)**.
3. The dialog shows at the top how many photos without GPS are among the selected ones.
4. Each field has a checkbox. **Only fields that are checked and non-empty are written.** Photos that have GPS data are never touched by this command.

| Field | Note |
| :--- | :--- |
| **Attraction** | Becomes the `Sublocation` and the `Title`; optionally a keyword as well. |
| **Region / state** | `State/Province`. |
| **City** | `City`. |
| **Country** | A drop-down list that you can also type into. The list follows the **Place name language** (Hungarian or English; English when set to "local language"). |
| **Country code** | Two-letter ISO code (e.g. `HU`). |
| **Keyword** | Also add the attraction name as a keyword. |
| **Overwrite filled fields** | When off, fields that are already filled stay as they are; when on, the values you entered replace them. |

### How country and country code work together

* If you pick the country from the list, or type its name (recognized in both Hungarian and English, case-insensitive), the **country code is filled in automatically** and both checkboxes are turned on.
* If you type only the country code (e.g. `at`) and the country field is empty, the **country name is filled in** in the current list language. If the country is already filled in, the plug-in does not change it.
* The plug-in converts the code to upper case. An invalid code (not two letters, or not a known ISO code) produces an error message and nothing is written.
* The Caption uses the full country name, not the code.

### Caption in manual fill

The `Caption` consists of the attraction, the city and the country, just as in the GPS-based path. Where you do not overwrite a field, the value already on the photo is used, so the Caption never contradicts the other fields. If you provided no attraction, city or country name, no Caption is created (a country code alone does not create one).

The plug-in remembers the values you entered last.

## General settings (Plug-in Manager)

Under **File > Plug-in Manager...**, after selecting GeoTagger, you find the rarely changed settings and the maintenance actions:

* **Interface language / Felület nyelve:** `English` (default) or `Magyar`. The menu item names always stay in English.
* **Contact e-mail:** goes into the `User-Agent` header of Nominatim and Overpass requests (recommended for courtesy and more reliable access).
* **Google API key:** the key for Places API (New). It is stored only in Lightroom's preferences and never written to the log.
* **ExifTool path:** if left empty, the plug-in tries to find it on the system. If it is installed elsewhere, use the *Browse...* button to set the file path.
* **Write log:** when on, it also writes a detailed run log for troubleshooting. Warnings and errors are always logged, even with this off (`geotagger.log` in `%APPDATA%\Adobe\Lightroom\GeoTagger\`).
* **Show log** *(button)*: opens the folder of `geotagger.log` in the file manager.
* **Clear cache** *(button)*: deletes the local cache (`cache.json`), so every place is looked up from the network again on the next run.

> **About the cache after updates:** if a new version changes the content of the cache, the plug-in discards the old addresses and landmarks on its own. This is independent of the plug-in's version number, so you usually do not need to delete anything by hand. If you still meet an outdated name (for example in the wrong language), the **Clear cache** button fixes it.

## Creating and restricting a Google API key

Using **Google Places API (New)** requires your own Google Cloud API key. The plug-in requests fields of at most the **Pro** category (`FieldMask: places.displayName,places.location,places.types`), which under Google's pricing valid from 2025 gives **5,000 free requests per month**, reset on the first day of the month (9:00 Hungarian time). [Please verify!](https://developers.google.com/maps/billing-and-pricing/pricing#places-pricing)

### 1. Set up the project and billing

1. Sign in to the [Google Cloud Console](https://console.cloud.google.com/).
2. In the top bar, create a new project (e.g. `GeoTagger`).
3. Link a billing account (**Billing**) to the project. Google requires this to activate the API, but within the free tier no money is charged.

### 2. Enable the required API

1. In the left menu choose **APIs & Services > Library**.
2. Find and **Enable** **Places API (New)**.
   * *The current GeoTagger version needs only **Places API (New)**; the other map APIs (Routes, Maps SDK, Address Validation, etc.) do not need to be enabled.*

### 3. Create and restrict the API key (important!)

1. Go to **APIs & Services > Credentials**.
2. Click **+ Create Credentials > API key** and copy the key.
3. Click the key's name to edit it, and under **API restrictions** choose **Restrict key**.
4. In the drop-down select only **Places API (New)** (optionally *Geocoding API* if you want to use it later), then click **Save**.
5. It is worth setting a quota limit and an alert if you do not want to pay.

### Request tracking (quota)

The plug-in counts how many Google requests you have used this month and calculates the remaining amount from the monthly quota. Every request that is sent and succeeds (HTTP 200) increases the counter by one; results served from the cache do not count, and neither do failed responses.

* **Remaining requests:** shown in the run dialog below the Google option, and the summary at the end shows the requests of that run and the remaining amount.
* **Automatic reset:** on the first day of the month (matching Google's billing period, around 9:00 Hungarian time) the counter resets to zero.
* **Stopping:** when the remaining amount reaches the *reserve* (default: 10), the Google search stops for the rest of that run, the other sources (Wikipedia, Overpass) keep working, and the summary reports it. It stays blocked in later runs until the quota grows (new month or manual edit).
* **Warning:** below the *warning threshold* (default: 250) the summary adds a separate line that the quota is running low.
* **Settings (Plug-in Manager):** monthly free quota (default: 5,000), **requests used so far** (enter the current value shown on the Google side, in the Google Cloud console: *APIs & Services > Places API (New) > Metrics*), reserve, warning threshold. The plug-in calculates the remaining amount.
* **Important:** the counter is an estimate and only counts your own requests. If you use the key in other programs too, or Google's billing period differs, adjust the used value by hand. Google's actual billing is always authoritative.

### 4. Enter the key in Lightroom

1. Open **File > Plug-in Manager...** and select GeoTagger.
2. Paste the key into the **Google API key** field.

## Good to know

* **Las Vegas and "Paradise":** most of the Las Vegas Strip is legally not in the city of Las Vegas but in an unincorporated town called Paradise. The map data follows this, so depending on the exact position of the photo the city field may sometimes say Paradise. Similar differences can occur in the outer districts of other large cities.
* **Missing region name:** in some countries the region appears under a different name in the address data (for example in Hungary the county is in the `county` field); the plug-in checks several fields.
* **Data sources:** the terms of use and rate limits of OpenStreetMap, Wikipedia and Google apply. The plug-in sends at most one request per second to Nominatim.

## Troubleshooting

* **Slow run:** the Overpass API servers are sometimes overloaded (HTTP 502 / timeout). If only **Google Places** or **Wikipedia** is enabled, processing usually finishes in seconds.
* **Log file:** warnings and errors are always logged. For a detailed log, turn on **Write log** in the Plug-in Manager, then click **Show log**.
* **No direction data:** check that ExifTool is installed and its path is correct. The diagnostic lines in the log show what the plug-in found.
* **A keyword did not appear:** the summary dialog tells you if a keyword was not found on a photo after writing; details are in the log.
* **Name in the wrong language:** a cache left over from an earlier run can cause it; clear the cache.

## About

* **Software architect:** Károly Szabó
* **Source Code & Download:** [https://github.com/bunnyhu/LR-geotagger](https://github.com/bunnyhu/LR-geotagger)
