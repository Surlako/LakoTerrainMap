# LakoTerrainMap

Minimap terrain artwork on individual WoW Forever zone maps, with exploration shading and mouse-wheel zoom.

## Install with WowUp

Select **WoW Forever**, open **Get Addons → Install from URL**, and paste:

https://github.com/Surlako/LakoTerrainMap

WowUp tracks GitHub Releases. Each release includes a `-forever.zip` and `release.json` identifying interface 16001.

## Features

- 48 terrain zone/city overview maps, including Hyjal, Riverglades and Zephras Isle.
- Current-character exploration: unexplored areas are desaturated and dimmed.
- Separate zone maps with mouse-wheel zoom, up to 8x by default, and drag panning.
- Zoom and viewed position remembered separately for every zone and dungeon floor, including after relogging.
- Player following while zoomed in; pauses over quest icons (including Questie and Naowh Forever), highlighted quest areas and while dragging. Resumes 5 seconds after dragging stops or the cursor leaves a quest icon/area. Zooming alone adds no delay.
- Reopening a map resumes following immediately if it was active. A paused view restores its saved position and waits 10 seconds before following resumes.
- Normal player/party markers, quest log and map data providers retained.
- Settings through `/ltm` or the Terrain button.
- Minimap artwork by default throughout the dungeon list: classic indoor dungeons and raids, plus the nine new Forever dungeons.
- 63 classic floor views and 24 additional minimap floor views. Proper dungeon maps replace the old surface-overview pages. Lower Blackrock Spire uses an Atlas minimap-based overview.
- Automatically selects your floor from native floor IDs or localized room names, and shows your current floor. Uncertain rooms show “unknown” without guessing.
- Manual floor browsing stays in place; My floor returns to your detected floor. The existing interaction/reopening delays apply to automatic changes.
- The Parchment/Minimap button changes artwork where both exist; floor buttons change levels. Single-floor maps hide unused navigation. Controls sit outside the clipped map viewport.
- Floor controls and the same zoom/reset controls inside instances.
- Native maps for Ironforge, Undercity, continents and other unsupported locations.

Inside dungeons, player following and the arrow depend on position data being available from the client.
Forever normally withholds those coordinates; when unavailable, the map remains usable for zooming
and browsing floors and explicitly shows that player position is unavailable. Indoor minimap layouts show the available room textures and floor layers. Some rooms, such as Dalaran's Underbelly, have no minimap textures in this dataset and are not invented. Lower Blackrock Spire's overview has no coordinate tracking.

Disable **LakoMap, OpenMap and High Fidelity World Map** while using LakoTerrainMap.
Quit and restart WoW once after installing this update so its added dungeon artwork is recognized.

This is an early test build: offline checks passed; live-client testing is still needed.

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
The addon code is MIT; exploration tables carry OpenMap's MIT license. Dungeon minimap layouts use Forever Dungeon Routes v1.5.6 (MIT). The separate Atlas LBRS image carries its GPL license and credits. See the included licenses
and `LakoTerrainMap/README.txt` for credits, controls and detailed limitations.
