LakoTerrainMap - WoW Forever overworld maps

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

Small red dots mark locations this character still needs to explore. Visit a dot
to discover its area; it disappears when the game's exploration progress updates.
Hover for the area name and coordinates. Dots stay small when zooming. Following
pauses while inspecting a dot and resumes 5 seconds after leaving it.
Dots work independently of unexplored desaturation and can be toggled in settings.

The native player/party pins, quest providers, quest log and map click handlers
are retained. Questie can continue using that map. Compatibility with every
Questie/UI configuration has not been verified in game.

CONTROLS
Mouse wheel: zoom toward the cursor, up to 8x by default.
Left-drag: pan while zoomed in.
Right-click: normal parent-map navigation.
Terrain button: settings.
-, +, Reset: zoom out, zoom in, fit the zone.

BUTTON APPEARANCE
EllesmereUI takes priority when both EUI and Naowh Forever are available.
The public EUI skinning API supplies the button look and selected UI font,
follows live theme changes, and respects EUI's third-party skinning toggle.
Without EUI's API, Naowh Forever's own button factory supplies its active skin.
Without either supported API, the normal Blizzard buttons remain available.
Buttons use even spacing that adapts to their widths and leaves the game's
bottom-right map button accessible. Tooltips preserve the UI's hover effects.

COMMANDS
/ltm             Open settings.
/ltm on          Enable terrain artwork.
/ltm off         Restore Blizzard's artwork.
/ltm fog         Toggle unexplored desaturation.
/ltm dots        Toggle unexplored-location red dots.
/ltm reset       Fit the current map.
/ltm status      Print the version, map ID, rendering state, exploration count, fog setting and dot count.

SETTINGS
Enable terrain artwork.
Desaturate unexplored areas.
Show unexplored locations (red dots), enabled by default.
Unexplored brightness: 20%-100%, default 60%.
Maximum zoom: 2x-12x, default 8x.
Options are account-wide; exploration progress is always the current character's.
Zoom and viewed position are saved separately per character and overworld zone. Zoomed-in outdoor
maps follow your player arrow, pausing while hovering quest icons (including Questie and Naowh Forever)/highlighted quest areas or dragging. Following resumes 5 seconds after dragging stops or you leave the quest icon/area. Zooming alone adds no delay.
Reopening a previously following view follows immediately. Reopening a paused view
restores its saved position and waits 10 seconds before following resumes.

MAP COVERAGE
48 distinct outdoor zone/city overview maps, including Mount Hyjal, Riverglades,
Shen'dralas and Zephras Isle. Both Zephras Isle map IDs are recognized.
Ironforge and Undercity retain Blizzard's maps, because the downloaded pictures
show the surface rather than their indoor/underground city layouts.
Only overworld maps are handled by this addon. Dungeon and raid maps, floor
selection and instance overlays are left to the game's normal map behavior.
After updating from an older dungeon-map version, restart WoW once to clear
its previously loaded overlay.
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
an addon-recorded walking trail. Only the character's live explored-map overlays
restore full color. Achievement/criterion APIs can expose account completion on
Forever, so they are not used to reveal terrain or hide exploration dots, even
when they appear to attribute completion to this character. Pending map data
stays gray until the game supplies the actual exploration overlays.
Our terrain layer sits above EUI/Naowh's unexplored-area artwork, below quest
areas and markers, so another addon's reveal art cannot cover our shading.

Exploration destinations: 549 locations across 43 overworld zones, derived from
OpenMap's generated Forever data, build 1.60.1.70245. These are destinations inside
the exploration ground, rather than centers of the artwork rectangles. Indoor
destinations may require entering a cave or building. Cities and Zephras Isle
have no exploration destinations in this dataset. Source snapshot and import
instructions are recorded in DiscoveryData.lua and tools/import_discovery.py.

VALIDATION / FIRST TEST BUILD
The addon passed Lua 5.1 syntax and offline integration checks using the current
Forever client UI source as an API reference. Checks cover all supported maps,
geometry, mask padding, partial exploration, fresh characters with account-wide
achievement completion, map switching, settings, zoom, disabling, conflict suspension, combat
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
Generated exploration/achievement data: OpenMap contributors, MIT; full license
is included in LICENSES\OpenMap-MIT.txt.
Native UI API reference: Blizzard's exported Forever UI code, mirrored at:
  https://github.com/reckhou/WoWBlzCode
Addon Lua code: LakoTerrainMap, MIT (LICENSE.txt).
Code licenses do not grant rights to Blizzard's game artwork.
