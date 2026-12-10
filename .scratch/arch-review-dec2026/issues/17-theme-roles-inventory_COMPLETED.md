# 17 — Inventory style roles per visual family

**What to build:** No code. A table, written into this ticket under "Roles", of the recurring style roles in each of the four chrome families (e.g. caption, value, card panel, section header, primary button). For each role: font, size, colour token, stylebox, and at least two current call sites. One-off overrides that fit no role get flagged. The human approves the table before 18 starts. Review §3.1.

**Blocked by:** None — can start immediately.

**Relevant files:** `docs/ui-vision.md` §2–§7, `theme/main_theme.tres`, `scenes/components/ui.gd`, `scenes/Main.gd` (`CardTheme.apply`, `_sync_theme`), `grep -rn add_theme_ scenes`. Source: `.scratch/arch-review-dec2026/architecture-review-dec2026.md` §3.1

**Status:** ready-for-agent (approved; 18 unblocked)

- [x] Roles table per family
- [x] Each role cites ≥2 call sites or is marked one-off
- [x] Human approval recorded under Comments

## Findings that shape the roles

- Counts: 779 `add_theme_*_override` in `scenes/`; 0 `theme_type_variation`. `main_theme.tres` styles Button, CheckBox/CheckButton, HSlider, Label (colour only), LineEdit, OptionButton, Panel/PanelContainer, PopupMenu, ProgressBar. `CardTheme.apply` (Main boot + `_sync_theme`) **overwrites** the Button/OptionButton/PopupMenu/LineEdit/Check/panel/bar/Label-colour entries from the Map-card tokens, so the .tres values for those are dead defaults. Only `default_font_size = 16` and the slider are .tres-owned.
- Families do not map 1:1 to files. The **Map-card look** (`MapCardStyle` over `data/map_palette.json` `card*` tokens, follows Map dark toggle) is used by Family 3 (map, vein_*) *and* by most off-map UI: ~60 files incl. all `modals/`, `hq_*` screens, `security*`, `vein_list`, `title`. It is the de facto "plain field-kit" of Family 4 and the chrome over Family 1 plates. Roles below are defined once under **Shared card kit** and referenced by F1/F3/F4.
- The helpers in `ui.gd` / `map_card_style.gd` already *are* the role factories (override clusters live inside them). Replacing the helper bodies with variations fixes most call sites without touching them.
- Font size is the worst offender: no ladder. Literals by frequency: 11 ×21, 10 ×15, 12 ×14, 9 ×8, 14 ×8, 13 ×8, plus 7, 15, 16, 18–28 and ~25 named consts. Role sizes below are the proposed ladder.
- Font face: only `Inter-Regular/SemiBold` (`messages_app.gd:15`), a serif (`bizbrief_app.gd:260`, `ticker_app.gd:671`, `short_pay_view.gd:111`), `_bold_font()` (`lodedinnit_app.gd` ×18), `RecipeBookPage.font()`. Everything else uses the engine default (no `default_font` in the theme).
- "Value" below means sizes/colours seen in code today; "proposed" means what 18 should define.

## Roles

Legend: size px · colour token · stylebox. Colours are `MapCardStyle` tokens (light `#f0eee6` paper / `#252e30` ink / `#65716c` dim / `#c0c8bb` line / `#dedfd3` sage / `#957019` gold / `#c8102e` action) unless stated.

### Shared card kit (Map-card look; F3 native, F4/F1 chrome)

| Role | Font / size | Colour | Stylebox | Call sites |
|---|---|---|---|---|
| CardPanel (popup/screen card) | default · n/a | paper fill, line border | `MapCardStyle.card_panel(18, .16)`: r18, margin 16/14, 1px border, shadow 18 @ (0,10) | `screens/map.gd:281`, `screens/vein_list.gd:26`, `components/vein_detail_panel.gd:29`, `screens/security_posts.gd:268` |
| CardPanelNested (card in list) | n/a | paper | `card_panel(14, .08)` via `MapCardStyle.card()` / `style_panel()` | `MapCardStyle.card` (`map_card_style.gd:142`), `style_panel` (`:226`); callers in `modals/*` |
| InsetPanel (section/row card inside a card) | n/a | sage @ .45, line border | `inset_panel()`: r12, margin 12/10 | `components/move_book.gd:43`, `modals/guard_detail_modal.gd:123`, `screens/map.gd:470` |
| Body label | 16 (theme default) | ink (`Label/font_color`, set by CardTheme) | none | `UI.label` (`ui.gd:115`); 258 `UI.muted_label` + 143 `UI.heading` callers |
| Heading | 20 default; 23 on cost figure | ink | none | `UI.heading` `ui.gd:99`; `screens/security.gd:97`, `screens/security_costs.gd:41` |
| MutedLabel (hint/reason) | 16 | `#8a8a8a` hard-coded (`UI._MUTED_COLOUR`, `ui.gd:150`) ≠ `cardMuted` token | none | `ui.gd:129`, `ui.gd:405`; 258 callers |
| CaptionLabel (section label / small dim) | 12 (also 11) | dim | none | `MapCardStyle.section_label` (`map_card_style.gd:195`); `security_posts.gd:140,228` (11), `:280` (12) |
| CardLabel (sized, ink) | 11–15 (12 ×22, 11 ×12, 14 ×12, 15 ×9, 13 ×6) | ink / dim / gold / band | none | `MapCardStyle.label` (`map_card_style.gd:96`); `security_posts.gd:163,175,277` |
| ValueLabel (qty/number) | 14 | ink (dim if disabled) | none | `stepper` `map_card_style.gd:289`, `quantity_slider` `:326` |
| ActionButton (quiet text button) | 16 | action (dim disabled) | `UI.action_button_style`: r8, margin 8/6, accent fill α 0 / .14 / .22 / 0 | `UI.style_action_button` `ui.gd:626`; `MapCardStyle.style_button` (`:105`); `CardTheme._apply_button` (`card_theme.gd:28`) |
| PrimaryButton (filled/outlined event action) | 16 | accent per action, α .12/.20/.30/.05, border 1.0 | `event.gd` `_action_button_style` = `UI.action_button_style` with margins 16/10, border α 1.0 (r8) | `screens/event.gd:878-885`, `:726`, `:739` — same factory as ActionButton, only larger margins + border; a variation of it, not a separate role |
| ChipButton (paper pill over art) | 16 | ink (dim disabled) | `_chip_style`: r16, margin 12/4, paper/sage/line | `map_card_style.gd:339,348`; callers over HQ diorama / combat stage |
| RoundButton (+/-) | 16 | ink | `action_circle_style`: sage r16, 32px | `map_card_style.gd:375`; `stepper` `:288` |
| OptionRow (list row) | 16 | ink (dim disabled) | `_row_style`: r10, margin 12/6, transparent / sage .6 / sage | `map_card_style.gd:249,269` |
| Pill (status) | 11 | dim / paper / gold | `skin(fill, 999)`, margin 9/2; kinds active/half/idle/plain | `map_card_style.gd:156` (all callers go through it) |
| Bar | n/a | sage track, gold fill | r4 | `MapCardStyle.style_bar` `:122`; theme `ProgressBar` (dead — overwritten) |
| Slider | n/a | line track, sage grab | r3, track margin 3 | `ui` `map_card_style.gd:317-324` |
| CheckRow | 16 | ink | transparent `_row_style` | `style_check_button` `map_card_style.gd:393` |
| ScreenMargin (outer padding) | n/a | n/a | constants L/R 16, T `top_bar_clearance()+16`, B `nav_bar_clearance()+16` | `screens/hq_dial.gd:47-50`, `hq_door.gd:29-32`, `security.gd:66-69`, `hq_floorplan.gd`, `hq_guard_kit.gd`; `event.gd:64` (16 only). Not theme-able (clearance is runtime) — keep as helper, not a variation. |

### Family 1 — Physical pixel art (chrome that sits on plates)

Plates themselves are art, no theme. Only overlay text and floating controls.

| Role | Font / size | Colour | Stylebox | Call sites |
|---|---|---|---|---|
| PlateCaption (label over art) | default · ~11–12 | white, black 1px shadow | none | `components/hq_diorama.gd:114-117`, `:165-168` |
| FloatChip | = ChipButton above | | | `hq_*` screens, combat stage (shared kit) |
| DialPanelText | const `PANEL_FONT_SIZE` / per-row `font_size` | per-row `row["color"]` | none | `components/dial_menu.gd:512,840,1421` |
| RecipeBookText | `px` per use; recipe font `RecipeBookPage.font()` | ink on page | page art | `components/recipe_book_page.gd:134,147,149`, `screens/hq_lab_bench.gd:494` — §11 documented font exception |

One-offs F1: `hq_lab_bench.gd:1070` outline stylebox; dial_menu's own panel look (diegetic) — leave out of theme.

### Family 2 — Phone-OS chrome (per-app palettes)

Each app owns a palette and font; there is **no common phone role set** today. Proposed: shared structural roles, per-app **colour variations** (a variation per app).

| Role | Font / size | Colour | Stylebox | Call sites |
|---|---|---|---|---|
| PhoneStatusText | 10–12 | text on dark, black α .8 shadow 1px | none | `components/phone_device_shell.gd:200-204` (+ `status_icon_row`) |
| AppTileName / Badge | 11 (name const `name_font_size`) | white, shadow α .45; badge `#c8102e` | `_frame_style` (const radius), bg `#1b1b1d` | `components/app_tile.gd:141-142,164-165,260-263` |
| PhoneCard | n/a | per-app card colour | `style` var per file | `phone_apps/bizbrief_app.gd:315` (`CARD #1b2a38`), `phone_apps/ticker_app.gd:95,196`, `phone_apps/lodedinnit_app.gd:384` (`CARD_FILL #303034`), `components/contact_cards.gd:663,676` |
| PhoneListRow / divider | 10–14 | per-app rule | thin rule | `contact_cards.gd` (`_FALLBACK_DIVIDER #424246`), `lodedinnit_app.gd` (`FEED_RULE`), `ticker_app.gd` (`NEWS_RULE`) |
| PhoneCaption (small muted) | 9–12 | `MUTED` per app (`#a9b5bd` bizbrief, `#999a9d` ticker/contact, `OLD_MUTED` grey lodedinnit) | none | `bizbrief_app.gd:270,320`, `contact_cards.gd:101,694`, `lodedinnit_app.gd:322` |
| PhoneBody | 12–14 | per-app ink (`PAPER #fbfaf6`, `NEWS_INK`, `_PHONE_TEXT_PRIMARY #ededee`) | none | `bizbrief_app.gd:261,322`, `ticker_app.gd:125`, `contact_cards.gd:92,696` |
| PhoneTitle / Wordmark | 19–28, bold/serif | brand | none | `lodedinnit_app.gd:160,169,352(24),522,775,811`, `bank_app.gd:60,109,135` (named consts), `bizbrief_app.gd:367` |
| PhoneAction (accent text button) | 11–14 | `ui_action_red` / app accent (`SIGNAL #e9353c`, plum) | accent-α fills | `contact_cards.gd:83,714`, `bizbrief_app.gd:904`, `lodedinnit_app.gd:148,198,265` |
| PhoneBubble (messages) | Inter 13–14 | `_FALLBACK_BUBBLE_*` | rounded | `messages_app.gd:117,163,232`, `ui.gd:386` `message_bubble` |
| Harrow's chrome | serif | brand green `#06472f` / gold `#efd079` | per-page (bottom-only round corners) | `phone_apps/property_app.gd:26-34,93,209,265,536` (documented exception §10) |

Apps and their fonts are not shared, so 18 would need 6–8 *colour* sets (bizbrief, lodedinnit, ticker, bank, property/Harrow's, messages/contacts, todo, factions) over shared structural variations. Lodedinnit alone has 143 overrides (18% of total) and 18 `_bold_font()` calls.

### Family 3 — Tube-diagram chrome

Map canvas is drawn (`map_canvas.gd`, `map_halos.gd`, `map_palette.gd`) and not Control-themed. Themeable parts reuse the Shared card kit:

| Role | Font / size | Colour | Stylebox | Call sites |
|---|---|---|---|---|
| MapBubble / VeinBubble card | 11–14 | ink/dim | `card_panel` | `components/map_bubble.gd:135,168`, `components/vein_bubble.gd:150` |
| VeinDetailPanel text/tiles | `size` param 11–15 | param colour; clear on hover tiles | tile hover style (`_tile_hover_style`, r10) | `components/vein_detail_panel.gd:225-228,236,408-418` |
| LegendHeader | 18 title + 18 chevron | `chromeInk #1a1a1a` (not `cardInk`) | `_card_style()`, header α .06/.12 ink | `components/map_legend.gd:52,57,88-94,118` |
| MapChrome pill / zoom buttons | 22 glyph | per toggle | `_pill_style()` (`PILL_RADIUS`) | `components/map_zoom_buttons.gd:71,82`, `map_controls.gd` |
| SegmentedControl (map sheet) | inherits default (16) | `_SEG_*` consts (`#e9353c`, `#172431`, `#fbfaf6`, `#a9b5bd`) | `seg_style` | `screens/map.gd:348`, `ui.gd:255-259` |

One-offs F3: `_SEG_*` palette in `ui.gd:255` duplicates bizbrief's NAVY/SIGNAL/PAPER/MUTED (`bizbrief_app.gd:108-114`) — same four hex values in two files.

### Family 4 — Field-kit HUD

| Role | Font / size | Colour | Stylebox | Call sites |
|---|---|---|---|---|
| NavLabel | 11 | `tint` per state | `_bg_style` panel | `components/nav_bar.gd:187,208,34` |
| CommandRow (combat command deck) | 18 (`COMMAND_ROW_FONT_SIZE`) | accent | `command_row_style`: no border, margins 10, α .08/.18, focus border 2; rule `#8a8a8a` α .35 | `components/ui.gd:576-607`, `components/combat_command_dock.gd:358,510,637-638` |
| CommandSurface / LevelBadge / RoundMenuBtn | badge const; 14 | colour param | `surface_style`; round btn 4 states | `combat_command_dock.gd:87,579-580,595-604` |
| DepartureBoardSign | 9–12, per `look["size"]` | palette `SIGN_*` ids (lettering/status/intent) | casing art | `components/turn_order_strip.gd:549-550,655-724` (19 overrides) |
| DarkKitPanel (combat prep, sell, guard kit) | 14–16 | `TEXT #ededee`, `MUTED #a6a7ab`, `LINE #47474d`, `BUTTON_BG #3b3b40` on `BG #222226` / `SURFACE #2c2c31` | `_style(fill, margin)` r8, no border | `screens/combat_prep.gd:8-13,346`, `modals/sell_menu_view.gd:12-17,1009`, `modals/guard_kit_view.gd:10-15,383` — **identical 6-colour palette and identical `_style` copy ×3**; one variation |
| EventCard (cream frame + image) | `EXPLAIN_CHIP_FONT_SIZE` chip | cream body, accent actions | `outer_style`, `blank_style`, `box` | `screens/event.gd:864,901,922,636-669` |
| NotificationBoard / TopBar | dot-matrix drawn | n/a | none | `components/top_bar.gd`, `dot_matrix_board.gd` (0 overrides; not themeable) |
| Combat stage text | `fx_data` / named consts | `colour` var | bead style | `components/combat_stage.gd:1398,1717-1718,2228,2341-2375,2575` (26 overrides, data-driven from FX) |

## One-off overrides (fit no role — flag, do not theme)

- `combat_stage.gd` floating damage/flag/pip text: size from FX data, colour from effect. Data-driven; leave.
- `hq_diorama.gd:114,165` caption white+shadow: only F1 overlay; a 1-role variation (PlateCaption) is optional.
- `ui.gd:255-259` `_SEG_*` hex literals (also in `bizbrief_app.gd:108-114`).
- `ui.gd:150` `_MUTED_COLOUR #8a8a8a` is hard-coded and ignores the dark toggle; `cardMuted` token exists for it. Also `ui.gd:571`, `contact_cards.gd:579`, `lodedinnit_app.gd:63`, `app_tile.gd:25` all spell the same grey.
- `event.gd` `_action_button_style` and three `_style(fill, margin)` copies (combat_prep, sell_menu_view, guard_kit_view) duplicate shared styleboxes.
- `turn_order_strip.gd` signage sizes/colours are palette ids per sign; only partly roleable.
- Per-app hex palettes (Family 2) are not drawn from `data/palette.json`: bizbrief, lodedinnit, ticker, bank, property, todo each carry literal hex consts.
- Phone-device sizes (`phone_device_shell.gd:101-104` margins 12/12/10/12) — structural, not a role.

## Suggested cut for 18 (Security pilot)

Security (`screens/security*.gd`) uses only the Shared card kit: CardPanel, InsetPanel (nested), Heading, CardLabel (11–15), CaptionLabel, ValueLabel, ActionButton, ChipButton, Pill, ScreenMargin. Roles proposed for first pass of 18: CardPanel, InsetPanel, Heading, BodyLabel, MutedLabel, CaptionLabel, CardLabel (a size ladder 11/12/13/14/15), ActionButton, Pill. Leave Family 2 per-app palettes and F4 DarkKit for the wider rollout decision.

Open questions for approval:
1. Font-size ladder: collapse 11/12/13/14/15 CardLabel into named sizes (Caption 11, Small 12, Body 14, Emphasis 15), dropping 13?
2. Fix `MutedLabel` (`#8a8a8a`) onto `cardMuted` token (changes dark-mode look slightly)?
3. `event.gd` PrimaryButton is `UI.action_button_style` with bigger margins + border: a `PrimaryButton` variation of ActionButton, yes?
4. DarkKit palette: keep as its own family-4 variation or retire into the Map-card dark tokens?

## Comments

Human approved the table; decisions on the open questions:
1. Font-size ladder: yes, collapse to named sizes (Caption 11, Small 12, Body 14, Emphasis 15); 13px labels round to 12 or 14.
2. MutedLabel moves onto the `cardMuted` token (dark mode gets `#9fa9a4`).
3. `event.gd` primary button becomes a `PrimaryButton` variation of ActionButton (larger margins 16/10 + 1px border).
4. DarkKit palette (combat_prep, sell_menu_view, guard_kit_view) stays its own family-4 variation; folding into Map-card dark tokens is deferred until after the pilot.
