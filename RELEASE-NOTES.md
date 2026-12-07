### Naowh Forever quest icons and saved positions

- Hovering Naowh Forever quest-giver and objective/turn-in icons now pauses following, with the same 5-second delay after leaving them.
- Remembers the viewed position as well as zoom for every zone and dungeon floor, per character and across relogs.
- Reopening a view that was following immediately follows your arrow again.
- Reopening a paused view restores its saved position and waits 10 seconds before following resumes.
- Dragging and quest hovers still pause following; zooming alone adds no delay. Resizing or zooming during a pause preserves its remaining time.

87 offline view/follow/dungeon regression scenarios passed, plus syntax, map geometry and exploration checks. Live-client testing is still needed. Dungeon arrows/following still require actual position data from the client.
