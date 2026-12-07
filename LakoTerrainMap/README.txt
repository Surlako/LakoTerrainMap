LakoTerrainMap 0.1.0 - WoW Forever

INSTALL
1. Exit WoW.
2. Extract the LakoTerrainMap folder into:
   World of Warcraft\_forever_\Interface\AddOns\
3. Check that the result is AddOns\LakoTerrainMap\LakoTerrainMap.toc.
4. Disable LakoMap, OpenMap and High Fidelity World Map while using this addon.
   LakoTerrainMap suspends its renderer if one of those is loaded.
5. Start the game, enable LakoTerrainMap and press M.

HOW IT WORKS
Each zone stays on its own map, using the normal world-map window and navigation.
The downloaded minimap artwork replaces the zone background. Unexplored areas
are desaturated and dimmed; explored shapes are drawn in full color using the
game's actual exploration masks. Your existing exploration progress is read
from the game; installing the addon does not reset or change it.

The native player/party pins, quest providers, quest log and map click handlers
are retained. Questie can continue using that map. Compatibility with every
Questie/UI configuration has not been verified in game.

CONTROLS
Mouse wheel: zoom toward the cursor, up to 8x by default.
Left-drag: pan while zoomed in.
Right-click outdoors: normal parent-map navigation.
Right-click in a dungeon: fit the current floor.
Dungeon < / > buttons: select floor. World: return to the normal world map.
Terrain button: settings.
-, +, Reset: zoom out, zoom in, fit the zone.

COMMANDS
/ltm             Open settings.
/ltm on          Enable terrain artwork.
/ltm off         Restore Blizzard's artwork.
/ltm fog         Toggle unexplored desaturation.
/ltm reset       Fit the current map.
/ltm status      Print the version, map ID, rendering state and exploration count.

SETTINGS
Enable terrain artwork.
Desaturate unexplored areas.
Unexplored brightness: 20%-100%, default 60%.
Maximum zoom: 2x-12x, default 8x.
Options are account-wide; exploration progress is always the current character's.
Zoom and viewed position are saved separately per character, zone and dungeon floor. Zoomed-in outdoor
maps follow your player arrow, pausing while hovering quest icons (including Questie and Naowh Forever)/highlighted quest areas or dragging. Following resumes 5 seconds after dragging stops or you leave the quest icon/area. Zooming alone adds no delay. The same timing applies to dungeon maps when player coordinates are available.
Reopening a previously following view follows immediately. Reopening a paused view
restores its saved position and waits 10 seconds before following resumes.

MAP COVERAGE
48 distinct outdoor zone/city overview maps, including Mount Hyjal, Riverglades,
Shen'dralas and Zephras Isle. Both Zephras Isle map IDs are recognized.
Ironforge and Undercity retain Blizzard's maps, because the downloaded pictures
show the surface rather than their indoor/underground city layouts.
Minimap artwork is the default across the classic dungeon/raid list and the nine
new Forever dungeons, including indoor rooms. There are 63 classic floor views,
24 additional minimap floor views. Surface overviews are no longer listed as
extra floors where proper dungeon maps exist.
The current-floor label uses native floor IDs and localized room names. The map
selects a known current floor automatically when opening or changing levels.
Manual floor browsing remains selected until you change floors again or reopen;
My floor returns immediately. Existing 5-second interaction pauses and 10-second
paused-view reopening behavior are respected before automatic switches.
A room spanning multiple levels stays unknown without a reliable floor signal.
Use the floor arrows for levels and Parchment/Minimap to change artwork where
both are available. Single-floor maps hide unused arrows. The map is clipped
inside a viewport separated from its controls and status labels.
Lower Blackrock Spire uses an Atlas minimap-based overview with its original
labels. It is an overview, rather than a separate room picture per floor.
Dungeon zoom and viewed position are remembered separately for each floor.
Live arrows/following require actual client coordinates; the overview has no
coordinate tracking. Dalaran's Underbelly has no minimap textures in this dataset.
Quit and restart WoW after updating to load the added Atlas artwork.
Each supported zone uses its normal rectangular map extent, so adjacent terrain
can appear around the edges. This is not a seamless cross-zone world map.

SOURCE ART
The art snapshot identifies client build 1.60.1.70938, and can differ from newer
game builds. It was exported at 512 pixels per minimap tile by MagicMap's demo:
  https://magic-map-outdoor.exe.xyz/
  https://github.com/benmills/MagicMap/blob/main/demo/export_tiles.py
The addon packages those same images as shared BLP2/BC1 textures with mipmaps,
at their original resolution. BC1 is a GPU-compressed format; there is no AI
upscaling or redrawing. Shared tiles avoid shipping all overlapping zone images
separately. Blank areas without source imagery retain a dark backdrop.

Exploration masks are loaded from your game client, not from made-up circles or
an addon-recorded walking trail. Existing OpenMap-generated exploration/criteria
tables supplement the live client API where Forever's newer artwork associates
several exploration criteria with one piece. Account-wide completion earned on
a different character is not used to reveal this character's map.

VALIDATION / FIRST TEST BUILD
The addon passed Lua 5.1 syntax and offline integration checks using the current
Forever client UI source as an API reference. Checks cover all supported maps,
geometry, mask padding, partial exploration, character-specific achievement
fallbacks, map switching, settings, zoom, disabling, conflict suspension, combat
deferral, texture-pool reuse and BLP mip chains. All 1,795 bundled textures were
decoded successfully while building.
It has not been run in a live WoW client. First check a partly explored zone,
zoom/pan, change zone and return, and verify your quest/player markers.
For troubleshooting, use /ltm status and report any Lua error verbatim.

Zoom additions are skipped under the gamepad UI, which retains native zoom.
Deeper native MapCanvas zoom can taint pin execution. Combat-restricted mouse
changes are deferred until combat ends. Waypoint chat links remain native; the
associated automatic OS clipboard slash-command copy is suppressed once the
zoom guard is engaged, because that action is forbidden from addon execution.

CREDITS
Game artwork: Blizzard Entertainment.
Published minimap image snapshot: MagicMap / Ben Mills.
Dungeon floor references: OpenMap contributors and Noobs Forever Dungeon Mapper,
MIT; licenses are in LICENSES. Numerical minimap FileDataIDs reference Blizzard's
own terrain imagery. Dungeon terrain file references were checked against the
WDT-generated numerical index at:
  https://github.com/benmills/MagicMap/blob/31c98863820b039846967fe46604a73ac9ba6965/Data/Tiles.lua
Generated exploration/achievement data: OpenMap contributors, MIT; full license
is included in LICENSES\OpenMap-MIT.txt.
Native UI API reference: Blizzard's exported Forever UI code, mirrored at:
  https://github.com/reckhou/WoWBlzCode
Dungeon room minimap layouts: Forever Dungeon Routes v1.5.6, Checkov23, MIT;
modified into this addon's floor data (LICENSES/ForeverDungeonRoutes-MIT.txt).
Source: https://github.com/Checkov23/ForeverDungeonRoutes/tree/8ce7b6b175f4cb69e333b12ef604b7faa284291b
Lower Blackrock Spire overview: Atlas, Dan Gilbert and the Atlas team, GPL;
see LICENSES/Atlas-GPL-2.txt and LICENSES/Atlas-ART-NOTICE.txt.
Addon Lua code: LakoTerrainMap, MIT (LICENSE.txt).
Code licenses do not grant rights to Blizzard's game artwork.
