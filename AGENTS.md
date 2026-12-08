# Project scope

LakoTerrainMap is an overworld-only addon. Keep dungeon and raid maps, instance
overlays, floor detection, and dungeon artwork out of this project unless the
user explicitly changes that scope.

Preserve overworld exploration shading, zone zoom/position memory, player
following, and the existing quest-hover and drag delays.

Run `python3 tools/check.py` before publishing. Pushes to `main` automatically
build and publish the next WowUp-compatible release through GitHub Actions.
