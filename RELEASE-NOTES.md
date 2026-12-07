### Minimap artwork throughout the dungeon list

- Indoor minimap rooms now replace parchment by default too: Wailing Caverns, Blackrock Depths, Maraudon, Gnomeregan, Dire Maul, Stockade, Sunken Temple and the rest of the classic dungeon/raid list.
- 63 classic floor views plus 25 additional minimap floor views, including the nine new Forever dungeons and Naxxramas. The 33 terrain overviews remain available.
- Lower Blackrock Spire uses an Atlas minimap-based overview with its original labels and credits; it is not a separate picture for each room.
- Parchment/Minimap switches artwork where both exist; floor arrows change levels. Saved zoom/position and the 5/10-second follow behavior are retained.

**Quit and restart WoW once after updating** so the added Atlas overview image is recognized. Updating with only /reload can leave a newly added texture unavailable until a full restart.

Player arrows/following still require actual usable client coordinates. The LBRS overview has no coordinate tracking. Dalaran's Underbelly has no minimap textures in the source dataset.

104 offline view/follow/dungeon regression scenarios passed, plus Lua/XML/TOC, geometry, exploration and archive checks. Live-client testing is still needed.
