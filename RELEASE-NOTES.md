### Follow delay

- Added the same 5-second pause after dragging and after leaving quest icons or highlighted quest areas, for zone and supported dungeon maps.
- Zooming alone keeps following immediately. Zooming during a pause preserves its remaining time.
- Stationary clicks and small cursor jitter do not start a drag pause.
- 61 offline view/follow/dungeon regression scenarios passed; live-client testing is still needed.

### Zoom memory and player following

- Remembers your zoom per zone and dungeon floor, including across relogs.
- Follows your player arrow while zoomed in on your current zone.
- Pauses following over quest icons (including Questie), highlighted quest areas and while dragging.
- Resumes following 5 seconds after dragging stops or the cursor leaves a quest icon/area. Further interactions restart the delay. Zooming alone adds no delay; fully zoomed-out maps stay still.

### Dungeon maps

- Press M inside supported instances to see the dungeon map automatically.
- 25 classic dungeon/raid instances with 63 map floors, plus terrain overviews for City of Dalaran,
  Excavation Site: Wetlands, Ruins of Lordaeron and The Hall of Thanes.
- Floor buttons, wheel zoom, drag panning, reset and separate zoom memory for every floor.
- World button returns to the normal map; reopening M shows the current dungeon again.
- Live dungeon arrows/following use client position data only. Forever normally withholds it;
  if unavailable, the arrow is hidden and the map says so. Other/new instances without imagery retain the normal map.

Offline regression checks cover remembered views, native/client resets, hover pauses,
character isolation, missing coordinates and entering/leaving dungeons. Live-client testing is still needed.
