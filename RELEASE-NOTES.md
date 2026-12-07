### Automatic floors and cleaner dungeon framing

- Shows your current dungeon floor and automatically selects it using native floor IDs or localized room names (216 room hints).
- Manual browsing stays on the floor you selected. My floor returns to your detected floor; an actual floor change or reopening can select the current floor automatically.
- Existing 5-second interaction pauses and 10-second paused-view reopening delays apply before automatic floor switches.
- Ambiguous rooms show unknown; a known floor without artwork is labelled map unavailable. No guessed floors or player positions.
- Removed the raw surface-overview pages where proper dungeon room maps exist, including the extra Zul'Farrak page shown in the report.
- Room artwork stays within a clipped viewport below the controls, with bounded status labels. Single-floor dungeons hide unused navigation and redundant title counts.
- Corrected Dalaran's Underbelly: missing interior imagery is not replaced with the surface above it.

126 offline regression scenarios passed, plus Lua/XML/TOC, geometry, exploration and archive checks. Live-client verification is still needed.
