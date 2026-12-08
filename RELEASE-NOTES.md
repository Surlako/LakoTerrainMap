### Fix invisible exploration dots

- Fix red exploration dots rendering underneath the terrain artwork. Dots now use the native POI layer above terrain and quest-area shading, below quest icons and the player marker.
- Keep small dot sizes, hover tooltips, character-specific exploration and existing follow delays.
- Correct offline frame-level handling so the old version fails the visibility check; include a partly explored Dun Morogh regression.

Update to **v0.1.11** in WowUp, then `/reload` in game. Dots are enabled by default; their setting is under Terrain / `/ltm`.

101 offline regression scenarios passed, plus Lua/XML/TOC, geometry, exploration and archive checks. Live-client verification is still needed.
