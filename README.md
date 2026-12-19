![Latest Release](https://img.shields.io/github/v/release/bunnyhu/LR-geotagger)
![Latest Release Date](https://img.shields.io/github/release-date/bunnyhu/LR-geotagger)

# GeoTagger – Lightroom Classic Plug-in

Automatic IPTC geolocation and landmark recognition plug-in for Adobe Lightroom Classic. Based on the images' GPS coordinates (and, if available, camera direction data read using ExifTool), it fills in the country, state/province, city, location (`Sublocation`), caption (`Caption`), and optionally the keyword fields.

![PLug-in Screenshot](https://github.com/bunnyhu/LR-geotagger/blob/main/_doc/preview_1.png)

## Key Features

- **Reverse Geocoding:** (country, county/state, city).
- **Point of Interest (POI) Search – freely combinable sources:**
  - **Google Places API (New):** recommended! Fast, accurate, localized results. The API usage is counted, and send warning if the limit is close.
  - **Wikipedia Geosearch API:** fast, free, keyless search for landmarks with Wikipedia articles.
  - **Overpass API (OSM):** detailed hiking and field points (springs, lookouts, rest areas) with multi-server fallback, though it is regularly overloaded and slow.
- **Direction-aware scoring:** Reads the `GPSImgDirection` data via ExifTool and prioritizes landmarks in the camera's line of sight.
- **Manual Geocode data:** Add location informations to the photos without GPS information.
- **Local cache:** Stores previously queried addresses, tiles, and points of interest (`pois`) locally, minimizing network traffic and API costs.

## Installation and Requirements

1. Download and extract the latest `zip file` from [Releases](https://github.com/bunnyhu/LR-geotagger/releases) to any location on your computer.
2. Follow the steps described in the ![MANUAL.md](https://github.com/bunnyhu/LR-geotagger/blob/main/src/MANUAL.md) or ![magyarul MANUAL-HU.md](https://github.com/bunnyhu/LR-geotagger/blob/main/src/MANUAL-HU.md) file.