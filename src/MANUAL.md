# GeoTagger – Lightroom Classic Plug-in

Automatic IPTC geocoding and landmark recognition plug-in for Adobe Lightroom Classic. Based on the photos' GPS coordinates (and camera direction data read via ExifTool, if available), it fills in the Country, ISO Country Code, State/Province, City, `Sublocation`, `Title`, `Caption`, and optionally keyword fields. For photos without GPS data, you can use a separate command to enter location data manually.

## Key Features

* **Reverse Geocoding:** Powered by the OpenStreetMap Nominatim API (country, state/province, city).
* **Landmark Search (POI) – freely combinable sources:**
  * **Google Places API (New):** recommended! Fast, accurate results in your chosen language (requires an API key and is free only up to a monthly limit).
  * **Wikipedia Geosearch API:** fast, free, key-free search for landmarks that have a Wikipedia article.
  * **Overpass API (OSM):** detailed hiking and outdoor points (springs, viewpoints, rest areas) with multi-server fallback, though it is frequently overloaded and slow.
* **Direction-aware scoring:** reads `GPSImgDirection` via ExifTool and prioritizes landmarks in the camera's line of sight.
* **Separate languages for place names and landmarks:** the city/state/country and the landmark name can use different languages (Hungarian, English, or local language).
* **Automatic Title and Caption:** if a landmark is found, it becomes the `Title`, and the `Caption` is formatted as `landmark, city, country`.
* **Manual entry for photos without GPS:** separate menu command with checkable fields, a country dropdown list, and ISO country code support.
* **Hungarian and English interface:** the UI language can be selected in the Plug-in Manager (default: English).
* **Local cache (`cache.json`):** stores previously queried addresses, tiles, and landmarks (`pois`) locally, minimizing network traffic and API costs.
* **Pre-run quick dialog:** displays the number of selected photos before each run and lets you adjust run options.
* **Google quota tracking:** the plug-in tracks used and remaining requests from the Google Places monthly free tier, stops Google searches when reaching the reserve threshold, and reports the status in the summary.
* **Automatic error log:** all warnings and errors are recorded in the log file without needing manual reporting; the end-of-run summary indicates if any occurred.

## Installation and Requirements

1. Extract the downloaded `zip file` from [Releases](https://github.com/bunnyhu/LR-geotagger/releases) to any folder on your computer.
2. In Lightroom Classic, open **File > Plug-in Manager...**.
3. Click the **Add** button and select the `folder` where you extracted the zip file.
4. *(Recommended)* Install **ExifTool** to read camera direction data. If it is in your system `PATH`, the plug-in will find it automatically; otherwise, you can specify its path in the Plug-in Manager. https://exiftool.org

## Usage

Two menu items are available under **Library > Plug-in Extras** (menu item names are always in English):

* **GeoTagger: Write location data to selected photos** – fills in location data for selected photos that have GPS coordinates.
* **GeoTagger: Fill in location data manually (photos without GPS)** – writes manually entered location data to selected photos that do not have GPS coordinates.

General settings (interface language, email, API key, ExifTool path, logging, cache) are available in **File > Plug-in Manager...** after selecting GeoTagger.

### Workflow (from GPS)

1. Select one or more photos with GPS data in Lightroom.
2. Run **Library > Plug-in Extras > GeoTagger: Write location data to selected photos**.
3. In the **run settings** dialog, verify the number of selected photos, choose your preferred options, and click **Start**.
4. At the end, the summary dialog shows how many photos were processed, how many landmarks and keywords were added, what was skipped, and whether any warnings were logged.

Photos without GPS data are skipped by this command.

## Run Settings in Detail

The following parameters can be configured in the pre-run dialog (the plug-in remembers your last used values):

| Setting | Description |
| :--- | :--- |
| **Place names language** | Language for country, state/province, and city names: `Hungarian` (Hungarian names in Hungary; abroad, the country in Hungarian and the state/city in English/local), `English`, or `Local language`. |
| **Landmarks language** | Language for landmark names, independent of place names: `Hungarian` (Hungarian in Hungary; abroad, Hungarian if available, otherwise English), `English`, or `Local language` (the language of that country). |
| **Cache distance (m)** | (Default: `150`) Within this distance, the plug-in reuses previously queried and locally stored address and landmark data without making new network requests. |
| **Search landmarks (Google Places)** | Uses the Google Places API (New) to find notable landmarks. Fast and accurate, but requires your own API key. |
| **Search landmarks (Wikipedia)** | Uses the Wikipedia Geosearch API to find locations with Wikipedia articles. Fast, free, and requires no key. Abroad, it also queries the local-language Wikipedia of that country. |
| **Search landmarks (Overpass)** | Searches OpenStreetMap Overpass servers for detailed outdoor points (e.g., springs, viewpoints, rest areas). Can be slower than the other two sources. |
| **Use camera direction** | (Default: On) If the photo's EXIF data contains camera orientation (`GPSImgDirection`), the plug-in prioritizes landmarks in that line of sight. |
| **Search radius with direction (m)** | (Default: `400`) Distance within which to search for landmarks when direction data is available. |
| **Search radius without direction (m)** | (Default: `150`) Distance within which to search for landmarks when no direction data is available. A tighter value to avoid distant, irrelevant locations. |
| **Landmark detection threshold** | (Default: `0.35`) The acceptance threshold between **Distant** (low number, permissive) and **Close** (higher number, strict). The plug-in scores every candidate by distance, direction match, and prominence. If even the best match does not reach this threshold, `Sublocation` is left empty. **Important:** even with a low value (e.g., `0.10`), **a closer match is always preferred** – the slider only sets the minimum score the plug-in will accept if no closer, better location is found. |
| **Overwrite filled fields** | When enabled, completely rebuilds all affected fields based on the current run (if no landmark is found, existing `Title` and `Sublocation` values are also cleared). When disabled, already populated fields are skipped. |
| **Add landmark name as keyword** | If a landmark is found, adds its name to the photo's Lightroom keywords as well. The plug-in verifies the keyword after writing and reports it in the summary and log if it could not be applied. |
| **Write ISO country code (e.g., HU)** | When enabled, fills in the IPTC `ISO Country Code` field with the two-letter country code (e.g., `HU`, `AT`). |

### Which Fields Are Written?

| Field | Content |
| :--- | :--- |
| `Country` | Country name according to the Place names language |
| `ISO Country Code` | Two-letter country code (if enabled) |
| `State/Province` | County / state / province |
| `City` | City / town / municipality |
| `Sublocation` | Name of the found landmark |
| `Title` | Name of the found landmark (if found) |
| `Caption` | `landmark, city, country` (without landmark: `city, country`; state/province is excluded) |
| Keyword | Name of the found landmark (if enabled) |

## Manual Entry for Photos Without GPS

If photos lack GPS data (for example, taken with an older camera or one without GPS), you can enter location data manually.

1. Select the photos (you can mix photos with and without GPS; the plug-in only modifies those without GPS).
2. Run **Library > Plug-in Extras > GeoTagger: Fill in location data manually (photos without GPS)**.
3. The dialog shows at the top how many photos without GPS are among your selection.
4. Every field has a checkbox next to it. **Only fields that are checked and non-empty will be written.** Photos that have GPS data are left untouched.

| Field | Notes |
| :--- | :--- |
| **Landmark** | Written to `Sublocation` and `Title`; optionally also as a keyword. |
| **State / Province** | `State/Province`. |
| **City** | `City`. |
| **Country** | Dropdown list, also editable. The list follows the **Place names language** (Hungarian or English; defaults to English when set to "Local language"). |
| **Country code** | Two-letter ISO code (e.g., `HU`). |
| **Keyword** | Adds the landmark name as a keyword as well. |
| **Overwrite filled fields** | When disabled, already filled fields are preserved; when enabled, the entered values overwrite them. |

### Country and Country Code Linking

* If you select a country from the dropdown or type its name (recognized in both Hungarian and English, case-insensitive), the **country code is filled in automatically**, and both checkboxes are checked.
* If you only type a country code (e.g., `at`) and the country field is empty, the **country name is filled in** using the current list language. If the country field is already filled, the plug-in does not overwrite it.
* The country code is automatically converted to uppercase. If an invalid code is entered (not two letters, or an unknown ISO code), an error message is shown and nothing is written.
* The Caption uses the full country name, not the country code.

### Caption in Manual Mode

The `Caption` is built from the landmark, city, and country, just like in GPS mode. Where a field is not overwritten, the value already present on the photo is used so the Caption remains consistent with the other fields. If no landmark, city, or country name is provided, no Caption is created (a country code alone does not create one).

The plug-in remembers your most recently entered values.

## General Settings (Plug-in Manager)

Under **File > Plug-in Manager...**, selecting GeoTagger gives access to less frequently changed settings and maintenance actions:

* **Interface language:** `English` (default) or `Magyar` (Hungarian). Menu item names always remain in English.
* **Contact email:** included in the Nominatim and Overpass `User-Agent` header (recommended for etiquette and more reliable access).
* **Google API key:** your key for Places API (New). Stored only in Lightroom's preferences and never written to the log file.
* **ExifTool path:** if left blank, the plug-in attempts to locate it automatically on your system. If installed elsewhere, use the *Browse...* button to select the executable path.
* **Write log:** when enabled, writes a detailed run log for debugging. Warnings and errors are always logged even when this option is off (`geotagger.log` in `%APPDATA%\Adobe\Lightroom\GeoTagger\`).
* **Show log** *(button)*: opens the folder containing `geotagger.log` in your file manager.
* **Clear cache** *(button)*: deletes the local cache (`cache.json`), so all locations will be queried fresh from the network on the next run.

> **About the cache after updates:** if a new version changes the cache format, the plug-in automatically discards old addresses and landmarks. This is independent of the plug-in version number, so you usually do not need to clear it manually. However, if you ever encounter an outdated name (e.g., in the wrong language), clicking **Clear cache** will resolve it.

### Request Count Tracking (Quota)

The plug-in counts how many Google requests you have used in the current month and calculates the remaining balance from your monthly quota. Every sent, successful (HTTP 200) request increments the counter by one; cached results and failed responses are not counted.

* **Remaining requests:** displayed under the Google option in the run dialog, and the end-of-run summary shows both the requests used in that run and the remaining balance.
* **Automatic reset:** on the 1st of each month (matching Google's billing cycle, around 9:00 AM CET/Hungarian time), the counter resets to zero.
* **Safety stop:** when the remaining balance reaches the *reserve* threshold (default: 10), Google search stops for the rest of the run while other sources (Wikipedia, Overpass) continue working, and this is noted in the summary. It remains paused on subsequent runs until the quota increases (either next month or via manual adjustment).
* **Warning:** below the *warning threshold* (default: 250), the summary displays a separate line alerting you that your quota is running low.
* **Settings (Plug-in Manager):** monthly free quota (default: 5,000), **requests used so far** (enter the current value shown in Google Cloud Console under *APIs & Services > Places API (New) > Metrics*), reserve threshold, and warning threshold. The plug-in calculates the remaining requests automatically.
* **Important:** the counter is an estimate and only tracks requests made by this plug-in. If you use the same key in another app or if Google's billing cycle differs, adjust the used count manually. Google's actual billing always takes precedence.

## Creating and Restricting a Google API Key

To use the **Google Places API (New)**, you need your own Google Cloud API key. The plug-in requests fields falling at most under the **Pro** tier (`FieldMask: places.displayName,places.location,places.types`), which under Google's 2025 pricing provides **5,000 free requests per month** and resets on the 1st of each month at 9:00 AM Hungarian time. [Verify here!](https://developers.google.com/maps/billing-and-pricing/pricing#places-pricing)

### 1. Set Up a Project and Billing

1. Go to the [Google Cloud Console](https://console.cloud.google.com/).
2. Create a new project from the top bar (e.g., `GeoTagger`).
3. Link a **Billing** account to the project. Google requires this to activate the API, though you will not be charged as long as you stay within the free tier.

### 2. Enable the Required API

1. In the left sidebar, go to **APIs & Services > Library**.
2. Search for and **Enable** **Places API (New)**.
   * *The current version of GeoTagger only requires **Places API (New)**; you do not need to enable any other Maps APIs (Routes, Maps SDK, Address Validation, etc.).*

### 3. Create and Restrict the API Key (Important!)

1. Go to **APIs & Services > Credentials**.
2. Click **+ Create Credentials > API key** and copy the generated key.
3. Click the key's name to edit it, and under **API restrictions**, select **Restrict key**.
4. From the dropdown list, select only **Places API (New)** (optionally *Geocoding API* if you plan to use it later), then click **Save**.
5. It is recommended to set up quota limits and budget alerts if you want to avoid any unexpected charges.

### 4. Enter the Key in Lightroom

1. Open **File > Plug-in Manager...** and select GeoTagger.
2. Paste the key into the **Google API key** field.

## Good to Know

* **Missing region name:** in some countries, the administrative region appears under a different field name in address data (for example, counties in Hungary use the `county` field); the plug-in checks multiple fields.
* **Data sources:** the terms of service and rate limits of OpenStreetMap, Wikipedia, and Google apply. The plug-in sends at most one request per second to Nominatim.

## Troubleshooting

* **Slow execution:** Overpass API servers are occasionally overloaded (HTTP 502 / timeout). If only **Google Places** or **Wikipedia** is enabled, processing typically completes in seconds.
* **Log file:** warnings and errors are always logged. For detailed logging, enable **Write log** in the Plug-in Manager, then click **Show log**.
* **No direction data:** verify that ExifTool is installed and its path is correct. Diagnostic lines in the log will show what the plug-in detected.
* **Keyword does not appear:** the summary dialog notifies you if a keyword could not be found on a photo after writing; details are recorded in the log.
* **Wrong language name:** this can be caused by a cached entry from a previous run; clear the cache.

## About

* **Software architect:** Karoly Szabo
* **Source Code & Download:** [https://github.com/bunnyhu/LR-geotagger](https://github.com/bunnyhu/LR-geotagger)