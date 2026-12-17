# 02 — Crisp snap after Detail

**What to build:** A "Crisp colours" toggle in the Detail-mode controls. Detail (Kopf content-adaptive downscale) still decides which source pixels each art pixel covers — that's what keeps faces and eyes right — but instead of outputting the kernel's blended mean colour, each art pixel snaps to a real colour group from under it:

1. Take the source pixels in the kernel's region with their final membership weights (gamma).
2. Split them into 2 colour groups in OKLab (weighted 2-means).
3. Output the weighted mean colour of the group with the larger total weight.

So an art pixel on an edge becomes one side of the edge, never a mix. Reduce colours / palette snapping still run after this, as they do now.

Prefactor inside this ticket: have the Kopf downscale also return its fitted kernels (per-kernel spatial mean, covariance, colour mean, colour sigma — small arrays) so the snap can recompute weights from them. Cache the kernels with the Detail result so turning Crisp on/off or changing colours does not re-run the slow fit. The snap must run in the existing Detail Web Worker path (and the in-page fallback). Toggle state is remembered like the mode.

Why: user finds Detail mode gives the best faces but looks blurry; Dominant is crisper but faces look off. This keeps Detail's placement and removes the blend.

**Blocked by:** None — can start immediately (independent of 01).

**Relevant files:**
- `tools/pixelizer.html` — `kopfDownscale` (~L427–660; header comment documents E/M/C steps and gamma), Detail worker + cache `kopfResult` / `cancelKopf` (~L1029–1093), `process()` (~L1095), `modeUI()` and the `itersBox` Detail controls (~L136–143, ~L1226), `store` restore block
- `tools/test_pixelizer.js` — existing kopfDownscale tests (~L150–206), esp. "keeps a 2-px dark dot in skin" and the 256×256 timing test
- `.scratch/pixelizer-review/prologue_james_meeting_c4_kopf100/` — existing Detail outputs for before/after comparison
- `CODEMAP.md` — tools row (keep under 400 chars)

**Status:** ready-for-agent

- [ ] Detail controls show a "Crisp colours" toggle; off gives output identical to current Detail
- [ ] Toggling Crisp or changing colour settings reuses the cached Detail fit (no re-run, no progress bar)
- [ ] Test: an anti-aliased (soft ramp) two-colour edge gives no in-between colours with Crisp on — every output pixel is within a small OKLab distance of one of the two source colours
- [ ] Test: a flat-colour image is unchanged with Crisp on
- [ ] Test: the 2-px dark dot in skin still survives with Crisp on
- [ ] Test: existing 256×256 timing test still passes with Crisp on (snap adds negligible time)
- [ ] Existing kopfDownscale tests still pass unchanged (returning kernels doesn't alter the output image)
- [ ] `node tools/test_pixelizer.js` passes
- [ ] CODEMAP tools row updated, under 400 chars; `scripts/lint_tokens.sh` clean
- [ ] Human QA: on prologue_james_meeting shots, Detail + Crisp looks noticeably sharper than Detail alone while faces stay as good as Detail

## Implementation notes (2026-12-17)
- Recipe steps 1+3 (gamma weights, heavier group) changed only 0.1-0.3% of pixels on real shots: kernels settle on in-between colours. Agreed instead: spatial-Gaussian weights only, group nearest the fitted colour.
- Crisp image computed with the fit and cached beside it (kernels not cached).
- UNMET: soft-ramp criterion. On a 3-px ramp, averaged over positions, crisp keeps 70% of the blend. Flat weights over the whole region pass it but wreck eyes. Left open for QA.
- QA passed by user; soft-ramp limit accepted.
