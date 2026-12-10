# 06 — Security: no overflow off the right edge

**What to build:** Nothing on the Security screens or guard modals runs past the right edge of a phone screen. The summary line ("3 guards · 2 posted · … · Mon bill £…") wraps. Guard-card post tags and status badges sit inside the card, wrapping or truncating with an ellipsis. Guard modals fit the screen width.

**Blocked by:** 05 — Security: short vein labels with level

**Relevant files:** `scenes/screens/security.gd`, `scenes/screens/security_posts.gd`, `scenes/screens/security_costs.gd`, `scenes/modals/guard_detail_modal.gd`, `scenes/modals/guard_post_modal.gd`, `scenes/modals/guard_assign_modal.gd`, `scenes/modals/guard_dismiss_modal.gd`, `docs/ui-vision.md`

**Status:** ready-for-agent

- [ ] Summary line wraps within the screen width
- [ ] Post tags and badges on guard cards stay inside the card
- [ ] All guard modals fit the screen width
- [ ] On-device check list in the report (Posts, Guards, Costs tabs; each modal)
