### Minimap-style dungeon artwork

- Zul'Farrak now opens with actual minimap terrain tiles instead of parchment artwork.
- Added all 33 indexed dungeon/raid terrain overviews and made terrain the default wherever available.
- Terrain/Floors switches to and from the 63 existing classic floor maps where both views exist. Dungeons without terrain retain their floor maps.
- Terrain and individual floors keep separate zoom and viewed-position memory. Existing classic floor saves and the older terrain-only saves are preserved.
- Dungeon status text stays above the artwork; the title leaves space for the controls.

Terrain overviews do not represent every level of multi-floor interiors. Player arrows/following still require actual coordinates from the client. The existing 5-second interaction pause and 10-second reopening pause are retained.

97 offline view/follow/dungeon scenarios passed, plus Lua/XML/TOC, geometry and exploration checks. Live-client testing is still needed.
