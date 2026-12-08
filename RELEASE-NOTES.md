### Buttons that match your UI

- Prefer **EllesmereUI** when both UI suites are installed. Its public skinning API supplies button styling and fonts, follows live theme changes, and respects its third-party skinning setting.
- Otherwise use **Naowh Forever**'s own themed button factory when available. Normal Blizzard buttons remain available without either supported API.
- Adapt spacing to the actual button widths. The native bottom-right map button stays accessible, and themed hover effects are preserved alongside tooltips.
- Include the recent fixes for invisible exploration dots and map-button tooltip errors.

Update to **v0.1.13** in WowUp, then `/reload` in game.

121 offline regression scenarios passed, including EUI priority, Naowh/native fallbacks, deferred skin callbacks, button clicks/tooltips and wider themed controls. Lua/XML/TOC, geometry, exploration and archive checks passed. Live-client verification is still needed.
