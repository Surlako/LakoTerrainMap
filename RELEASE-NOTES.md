### Overworld maps only

- Removed custom dungeon and raid maps, instance overlays, automatic floor detection and dungeon map controls.
- Removed dungeon-only map data, imported overview artwork and their build dependencies.
- Retained overworld terrain maps, exploration shading, per-zone zoom/position memory, player following, Naowh/Questie hover exceptions, and the existing 5/10-second pause behavior.
- Dungeon and other unsupported maps use their normal native behavior; LakoTerrainMap's controls stay hidden there.

Update in WowUp and restart WoW once to unload the old dungeon overlay.

66 overworld view/follow regression scenarios passed, plus Lua/XML/TOC, geometry, exploration and archive checks. Live-client verification is still needed.
