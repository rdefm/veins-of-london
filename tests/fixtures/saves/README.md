# Golden save fixtures

One warmed-game save per supported save version (`SaveManager.MIN_SUPPORTED_VERSION`..`SAVE_VERSION`), plus `save_vN.golden.json`: the state after `SaveManager.import_string()`. `tests/test_save_goldens.gd` fails if a load result changes.

Each fixture is a new game plus 9 `TimeSystem.daily_tick()` days, written by `scripts/export_save_fixture.gd` at the commit that last wrote that version. v16 also seeds a Dial and a Movement so the v16->v17 drop has something to remove.

| Fixture | Source commit | Notes |
|---|---|---|
| `save_v16.json` | `56eac7a4` (parent of v17 bump `7d93213f`) | `legacy` arg |
| `save_v17.json` | `23f6e79c` (parent of v18 bump `6380717f`) | |
| `save_v18.json` | `5d1b6dea` (main when written) | |

Regenerate a fixture: `git worktree add --detach ../wt <commit>`, copy `scripts/export_save_fixture.gd` in, run `godot --headless -s scripts/export_save_fixture.gd -- <out> [legacy]`, remove the worktree.
Regenerate goldens (intended load change only): `godot --headless -s scripts/export_save_goldens.gd`, review the diff.
When `SAVE_VERSION` bumps, add a fixture for the new version and extend `VERSIONS` in the exporter and the test.
