# LakoTerrainMap

Overworld maps using the uploaded **HFWM Art 2.0.0** pack as the only bundled artwork source, with exploration shading and mouse-wheel zoom.

## Install with WowUp

Select **WoW Forever**, open **Get Addons → Install from URL**, and paste:

https://github.com/Surlako/LakoTerrainMap

Update in WowUp and restart WoW once after this artwork replacement so the new texture files are available.
Disable LakoMap, OpenMap and High Fidelity World Map while using LakoTerrainMap. HFWM and its Art addon are not required.

## Features

- The uploaded artwork replaces the previous texture pack. No alternate art mode and no old-art fallback.
- Azeroth, Kalimdor and Eastern Kingdoms use the pack's 8192 × 5461 overview artwork.
- Individual zones and outdoor cities on the two continents use crops of those same images, positioned with the game's own map rectangles. This is continent-resolution artwork rather than separate higher-density zone exports.
- Character-specific exploration shading stays on individual zone maps. Only live explored-map overlays restore color; achievement completion cannot reveal a fresh character's terrain.
- Small red dots mark undiscovered exploration destinations (549 known destinations across 43 zones), with hover names and coordinates. Toggle in `/ltm` or with `/ltm dots`.
- Normal overview-map behavior on the world and continent views; no achievement-based continent revelation.
- Zoom and position saved per character and map. Player following, quest/Naowh hover exceptions, 5-second interaction delays and the 10-second paused-view reopening delay are retained.
- EUI-first button styling, Naowh fallback, automatic button spacing and space for the native corner control.
- Existing player/party pins, quest providers, quest log and native map navigation remain available.
- `/ltm` or the Terrain button opens settings.

The archive does not contain Zephras Isle artwork. Its maps use the native game artwork. Ironforge, Undercity and unsupported maps also remain native. A zone whose map rectangle is unavailable remains native until the game supplies valid coordinates; the addon never guesses a crop.

Dungeon and raid maps remain outside this project's scope.

## Updates and local builds

Each push to main validates, packages and publishes the next WowUp-compatible release.
Run `python3 tools/check.py` with `lupa==2.8`, then `python3 tools/package.py --version 0.1.15`.

`art-source.json` pins HFWM Art 2.0.0 by URL and SHA-256. All 2,112 used BLP files were compared byte-for-byte with the uploaded archive. Builds extract only the three used HD image sets; they omit duplicate Original sets, PSDs, HFWM code and the old bootstrap artwork. A local copy of the pinned ZIP may be passed with `--art-archive`.

Code is MIT; game artwork belongs to Blizzard Entertainment. See `LakoTerrainMap/LICENSES/HFWM-Art-NOTICE.txt` for artwork provenance and the included OpenMap license for exploration destinations.

Offline checks passed. Live-client verification of artwork alignment is still needed.
