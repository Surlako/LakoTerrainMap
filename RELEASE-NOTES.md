### Fix map controls and invisible exploration dots

- Fix the Lua error when hovering **Terrain**, **-**, **+** or **Reset**. Tooltips now supply numeric opacity before the text-wrap flag.
- Include v0.1.11's red-dot visibility fix: exploration dots render above terrain and quest-area shading.
- Shift the button row 44 pixels left to keep the native bottom-right map button accessible.
- Preserve character-specific exploration, dot sizes, hover tooltips, zoom memory and existing follow delays.

Update to **v0.1.12** in WowUp, then `/reload` in game.

106 offline regression scenarios passed, including all four button hover/leave callbacks, reserved corner space and the corrected native frame-layer checks. Lua/XML/TOC, geometry, exploration and archive checks passed. Live-client verification is still needed.
