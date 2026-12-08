### Replace the artwork with your uploaded HFWM pack

- Use **HFWM Art 2.0.0** as the only bundled artwork. Remove the old minimap texture pack; no alternate art mode or old-art fallback.
- Draw individual zones from crops of the uploaded continent images, using the game's map rectangles. Use the same pack for Azeroth, Kalimdor and Eastern Kingdoms overviews.
- Keep zone exploration shading, red discovery dots, EUI-first buttons, map memory and follow delays. World/continent overviews keep normal overview behavior.
- Zephras Isle is not present in the archive and uses native artwork. Dungeon maps remain excluded.
- All 2,112 used BLP files match the uploaded RAR byte-for-byte. HFWM itself is not required.

Update to **v0.1.15** in WowUp and **restart WoW once** for the new artwork files.

156 offline regression scenarios passed, including source cropping, last-row padding, fresh-character exploration and map switching. Lua/XML/TOC, 50-map geometry and replacement archive checks passed. Live-client artwork alignment still needs verification.
