LakoTerrainMap - WoW Forever overworld maps

INSTALL / UPDATE
Install https://github.com/Surlako/LakoTerrainMap through WowUp, or extract the
LakoTerrainMap folder into _forever_/Interface/AddOns while WoW is closed.
Restart WoW once after updating to the replacement artwork.
Disable LakoMap, OpenMap and High Fidelity World Map while using this addon.
HFWM and its separate Art addon are not required.

ARTWORK REPLACEMENT
The uploaded HFWM Art 2.0.0 pack is the only bundled artwork source. The old
minimap tile pack is removed from new builds, with no alternate artwork mode.
The archive has three HD overview images, stored as 2,112 unchanged BLP tiles:
Azeroth, Kalimdor and Eastern Kingdoms, each 8192 x 5461 pixels.
Individual zones use crops of the corresponding continent image. The game's
C_Map.GetMapRectOnMap supplies the exact zone rectangle; native player, quest
and exploration positions keep their existing map-coordinate system. A zone
without a valid rectangle stays native; no coordinates are guessed.
The cropped zone views have the source continent image's pixel density.

47 zone/city map IDs can use the two continent sources, plus the world and
both continent overviews. Zephras Isle is absent from the archive and uses
native artwork. Ironforge, Undercity and unsupported maps also remain native.
Dungeon and raid maps, floor detection and instance overlays are excluded.

EXPLORATION
Individual zone maps keep character-specific unexplored desaturation/dimming.
Only live explored-map overlays restore full color. Achievements and criteria
are not used to reveal terrain or hide discovery dots. A fresh character does
not inherit another character's exploration. Other UI addons' reveal overlays
stay below our terrain shading, with quest areas and markers above it.
World and continent overviews use normal overview-map behavior.

Small red dots mark known locations still to explore (549 destinations in
43 zones), using OpenMap-generated Forever exploration ground coordinates.
They disappear as the character explores. Hover for names and coordinates.
Cities and Zephras Isle have no discovery destinations in that dataset.

CONTROLS / COMMANDS
Mouse wheel: zoom. Left-drag: pan while zoomed. Right-click: native parent map.
Terrain: settings. -, +, Reset: zoom out, zoom in, fit the current map.
/ltm: settings; /ltm on or off: artwork; /ltm fog: unexplored shading;
/ltm dots: discovery dots; /ltm reset: fit map; /ltm status: diagnostics.
Settings include unexplored brightness (20%-100%) and maximum zoom (2x-12x).
EllesmereUI styling takes priority over Naowh Forever's button factory.
Without either supported UI API, the normal Blizzard buttons remain available.

VIEW MEMORY / FOLLOWING
Zoom and position are saved per character and map. Zoomed views follow the
player where native player coordinates are available. Following pauses over
quest icons (including Questie and Naowh Forever), highlighted quest areas,
discovery dots and while dragging. It resumes 5 seconds after leaving a hover
or finishing a drag. Zooming alone adds no delay. A previously following view
follows immediately on reopening; a paused view restores its saved position
and waits 10 seconds. Gamepad UI retains native zoom behavior.

ART PROVENANCE / BUILD
HighFidelityWorldMap / Sectimus, HFWM Art 2.0.0:
https://github.com/Sectimus/HighFidelityWorldMap/releases/tag/art-v2.0.0
All 2,112 used files match the uploaded RAR byte-for-byte. No HFWM runtime code,
duplicate Original art, PSD tracing sources or old bootstrap images are bundled.
The release ZIP and its checksum are pinned in art-source.json for WowUp builds.
Game artwork belongs to Blizzard Entertainment. See LICENSES/HFWM-Art-NOTICE.txt.
Addon code is MIT. Discovery data: OpenMap contributors (LICENSES/OpenMap-MIT.txt).

VALIDATION
Lua 5.1 syntax, XML/TOC, native crop geometry, tile padding, live exploration,
fresh-character shading, UI integration, view/follow behavior and release
archive checks pass offline. Live-client verification is still needed.
Use /ltm status and report any Lua error verbatim when troubleshooting.
