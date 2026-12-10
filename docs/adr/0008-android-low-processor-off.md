# Low-processor mode stays off on Android

Decision record for `arch-review-dec2026` ticket 12.

## Decision

- `run/low_processor_mode=true` (desktop) but `run/low_processor_mode.android=false` in `project.godot`.
- **Why:** with the GL Compatibility renderer on Android, low-processor mode made the continue tap flicker for a split second (Godot issue #85190: buffer swap on a frame the engine didn't draw). Disabling it fixed the flicker.
- **Cost:** Android draws idle frames (battery). Mitigated by animated components idling their own `_process` when hidden or under reduced motion (e.g. `DialMenu`).

## Re-test condition

Re-test `low_processor_mode.android=true` only when upgrading Godot or switching renderer away from GL Compatibility, and #85190 is closed or fixed in that version. Check on-device: tap through events (image change, same image, into options); no flicker. If it flickers, keep it off.
