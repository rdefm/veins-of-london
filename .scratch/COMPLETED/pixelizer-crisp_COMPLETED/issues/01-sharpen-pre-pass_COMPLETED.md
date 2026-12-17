# 01 — Sharpen step before the grid

**What to build:** A "Sharpen" control in the pixelizer's Clean-up panel that sharpens the source image (unsharp mask) before the grid samples it, so soft, anti-aliased AI-render edges are pushed toward one side instead of surviving as in-between tones. It runs after contrast/saturation/flatten and feeds every cell-colour mode, including Detail. Two sliders: Radius (blur radius of the mask, in source px; a sensible default is about half the cell size) and Strength (how much of `source − blurred` is added back). Off by default (Strength 0). Like the other heavy clean-up steps, it is cached until its settings change and applies on slider release rather than while dragging. Settings are remembered like the other controls.

Why: AI art comes out of the pixelizer looking unfocused because the source's soft edges become blended pixel colours. Detail mode keeps faces best but averages its colours; sharpening the input reduces how much there is to average. Risk is halos at high strength, so the default range should stay moderate.

**Blocked by:** None — can start immediately.

**Relevant files:**
- `tools/pixelizer.html` — "Image maths (pure)" section (add the pure unsharp function beside `kuwahara` / `adjustColour`), `cleaned()` (~L1005, cache key + order of steps), Clean-up fieldset (~L99–115), clean-up slider wiring (~L1241–1265), `store` restore block at the end
- `tools/test_pixelizer.js` — add the new function to the exported `names` list and tests
- `CODEMAP.md` — tools row (pre-clean list gains sharpen; row must stay under 400 chars)

**Status:** ready-for-agent

- [ ] Clean-up panel shows a Sharpen section with Radius and Strength sliders; Strength 0 = off and produces a result identical to before
- [ ] Sharpening applies before the grid in Dominant, Average and Detail modes (Detail re-runs when sharpen settings change)
- [ ] Test: a flat-colour image is unchanged by sharpening
- [ ] Test: a soft linear ramp between two colours becomes steeper (higher contrast across the edge), with every channel clamped to 0–255
- [ ] Test: alpha is untouched; fully transparent pixels stay transparent
- [ ] `node tools/test_pixelizer.js` passes
- [ ] CODEMAP tools row updated, under 400 chars; `scripts/lint_tokens.sh` clean
- [ ] Human QA: on a prologue_james_meeting shot in Detail mode, Strength ≈ moderate visibly reduces blur without bright/dark halos around outlines
