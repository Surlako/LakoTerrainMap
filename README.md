# LakoTerrainMap

Overworld-only minimap terrain artwork on individual WoW Forever zone maps, with exploration shading and mouse-wheel zoom.

## Install with WowUp

Select **WoW Forever**, open **Get Addons → Install from URL**, and paste:

https://github.com/Surlako/LakoTerrainMap

WowUp tracks GitHub Releases. Each release includes a `-forever.zip` and `release.json` identifying interface 16001.

## Features

- 48 terrain zone/city overview maps, including Hyjal, Riverglades and Zephras Isle.
- Current-character exploration: unexplored areas are desaturated and dimmed.
- Terrain colors use the character's live map exploration only. Account achievement/criterion completion never reveals terrain or hides exploration dots. The terrain layer stays above EUI/Naowh's unexplored-area artwork, with quest areas and markers above it.
- Small red dots mark places still to explore (549 destinations across 43 overworld zones). Dots disappear as this character explores; hover for the area name and coordinates. Toggle them in `/ltm` or with `/ltm dots`, independently of exploration shading.
- Separate zone maps with mouse-wheel zoom, up to 8x by default, and drag panning.
- Zoom and viewed position remembered separately for every overworld zone, including after relogging.
- Player following while zoomed in; pauses over quest icons (including Questie and Naowh Forever), highlighted quest areas and while dragging. Resumes 5 seconds after dragging stops or the cursor leaves a quest icon/area. Zooming alone adds no delay.
- Reopening a map resumes following immediately if it was active. A paused view restores its saved position and waits 10 seconds before following resumes.
- Hovering an exploration dot pauses following too, with the same 5-second delay after leaving.
- Normal player/party markers, quest log and map data providers retained.
- Settings through `/ltm` or the Terrain button.
- Map controls match EllesmereUI through its skinning API, with EUI preferred when both suites are installed. Without EUI's API, Naowh Forever's own button factory supplies its active skin. Normal buttons remain available without either suite. The row adapts to button widths and leaves the native bottom-right control clear.
- Native maps for Ironforge, Undercity, continents and other unsupported locations.

This project handles overworld maps only. Dungeon and raid maps, floor detection,
instance overlays and dungeon artwork are outside its scope; their normal map behavior is left alone.

Disable **LakoMap, OpenMap and High Fidelity World Map** while using LakoTerrainMap.
After updating from a version with dungeon maps, restart WoW once to unload the old map overlay.

This is an early test build: offline checks passed; live-client testing is still needed.
Exploration destinations use OpenMap's generated Forever data (build 1.60.1.70245).
Cities and Zephras Isle have no exploration destinations in this dataset; no dots are invented for them.

## Updates

Every push to `main` validates, packages and publishes the next `0.1.x` release automatically.
After the workflow finishes, click **Check Updates** in WowUp. WowUp also checks periodically;
its **Auto Update** setting can install detected releases automatically.

No account tokens or extra release credentials are required: the workflow uses its repository-scoped GitHub Actions token.

## Artwork and builds

The source code is in `LakoTerrainMap/`. The large artwork stays in the permanent bootstrap release
`v0.1.0`, rather than being duplicated in Git history. `art-source.json` pins that ZIP's SHA-256;
builds verify it and extract only the terrain textures. Keep the bootstrap release and its ZIP.

Run `python3 tools/check.py` with `lupa==2.8`, then `python3 tools/package.py --version 0.1.1`
to build locally. A local bootstrap ZIP can be supplied with `--art-archive`.

Art is from client snapshot **1.60.1.70938** and belongs to **Blizzard Entertainment**.
The addon code is MIT; exploration tables carry OpenMap's MIT license. See the included licenses
and `LakoTerrainMap/README.txt` for credits, controls and detailed limitations.
