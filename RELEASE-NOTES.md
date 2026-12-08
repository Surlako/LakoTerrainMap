### Fix fresh characters appearing fully explored

- Remove the achievement/criterion fallback that could color every region on a fresh character. Terrain color now comes only from the character's live explored-map overlays.
- Stop hiding red exploration dots based on achievement completion. Dots use actual explored overlays and explored ground at their locations.
- Keep our terrain shading above EUI/Naowh's unexplored-area artwork, while quest areas and markers stay above the terrain. Their saved settings remain unchanged.
- Add fog and dot counts to `/ltm status`. Keep EUI-first button styling, clear corner controls, tooltip fixes and existing follow behavior.

Update to **v0.1.14** in WowUp, then `/reload` in game. Keep **Desaturate unexplored areas** enabled in `/ltm`.

Reproduced the reported Burning Steppes failure: the old code added all 10 regions from account criteria with an empty live exploration list; the corrected code adds 0. All 136 offline regression scenarios and Lua/XML/TOC, geometry, exploration and archive checks passed. Live-client verification is still needed.
