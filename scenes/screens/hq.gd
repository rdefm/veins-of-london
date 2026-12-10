class_name HqScreen
extends Control

var _diorama: HqDiorama
var _debug_overlay_enabled: bool = false
var _guard := RenderGuard.new()
# UI-local, session-wide: survives HQ re-entry, never saved.
static var _zone_labels_enabled: bool = false

func _ready() -> void:
	UI.anchor_full_rect(self)
	var flags: Dictionary = GameState.state["flags"]
	if flags["homeRaidEventPending"] and not flags["homeRaidEventSeen"]:
		Events.start_event("prologue_home_raid_intro")
		return
	if flags["securityIntroPending"] and not flags["securityIntroSeen"]:
		Events.start_event("security_office_intro")
		return

	EventBus.state_changed.connect(_refresh)
	_refresh()

func _refresh(force: bool = false) -> void:
	if is_queued_for_deletion():
		return
	if force:
		_guard.invalidate()
	if not _guard.changed(_render_signature()):
		return
	for child in get_children():
		child.queue_free()
	_diorama = null

	if not GameState.state["flags"]["homeUnlocked"]:
		_build_locked_view()
	else:
		_build_room_view()

# Everything the views read: unlock, room tier, installed lock, pending raid
# and the screen-local toggles.
func _render_signature() -> String:
	var state: Dictionary = GameState.state
	var home: Dictionary = state["home"]
	return "%s#%s#%s#%s#%s#%s" % [
		state["flags"]["homeUnlocked"], home["tier"], home["security"].has("lock"),
		home["pendingRaid"], _debug_overlay_enabled, _zone_labels_enabled,
	]

func _build_locked_view() -> void:
	_build_locked_background()

	var content := UI.screen_body(self)
	content.add_child(UI.back_to_home_button())

	var c := MapCardStyle.card()
	c["content"].add_child(MapCardStyle.section_label("Actions", 14))
	c["content"].add_child(MapCardStyle.text_button(GameData.DAY_CLOCK["restLabel"], func(): TimeSystem.do_rest()))
	if Home.has_pending_raid():
		c["content"].add_child(MapCardStyle.text_button("Defend", func(): Home.prepare_defend()))
	content.add_child(c["panel"])
func _build_locked_background() -> void:
	var bedsit_plate: Dictionary = GameData.HQ_VISUALS["rooms"]["bedsit"].duplicate(true)
	bedsit_plate["regions"] = {}
	var background := HqDiorama.new()
	background.build(bedsit_plate)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.position = Vector2(0.0, UI.top_bar_clearance())
	add_child(background)

func _build_room_view() -> void:
	var home: Dictionary = GameState.state["home"]
	var rooms_visuals: Dictionary = GameData.HQ_VISUALS["rooms"]
	var plate: Dictionary = rooms_visuals.get(home["tier"], rooms_visuals["bedsit"])
	plate = _security_lock_installed_plate(plate, home).duplicate(true)
	if plate["regions"].has("rest"):
		plate["regions"]["rest"]["caption"] = GameData.DAY_CLOCK["restLabel"]

	_diorama = HqDiorama.new()
	_diorama.build(plate)
	_diorama.set_debug_overlay_enabled(_debug_overlay_enabled)
	_diorama.set_zone_labels_visible(_zone_labels_enabled)
	_diorama.position = Vector2(0.0, UI.top_bar_clearance())
	_diorama.gui_input.connect(_on_diorama_gui_input)
	add_child(_diorama)
	var debug_toggle := MapCardStyle.chip_button("Debug regions" if not _debug_overlay_enabled else "Debug regions ✓", _on_debug_toggle_pressed)
	debug_toggle.position = Vector2(4.0, UI.top_bar_clearance() + 4.0)
	add_child(debug_toggle)
	var study_button := MapCardStyle.chip_button("Study", func(): Modal.open("hq_study"))
	study_button.position = Vector2(4.0, UI.top_bar_clearance() + 44.0)
	add_child(study_button)
	var meditate_button := MapCardStyle.chip_button("Meditate", func(): Modal.open("hq_meditate"))
	meditate_button.position = Vector2(4.0, UI.top_bar_clearance() + 84.0)
	add_child(meditate_button)
	var help_button := MapCardStyle.chip_button("? ✓" if _zone_labels_enabled else "?", _on_zone_labels_toggle_pressed)
	help_button.position = Vector2(4.0, UI.top_bar_clearance() + 124.0)
	add_child(help_button)

func _security_lock_installed_plate(plate: Dictionary, home: Dictionary) -> Dictionary:
	if not home["security"].has("lock"):
		return plate
	var security_region: Dictionary = plate.get("regions", {}).get("security", {})
	var installed_image: String = security_region.get("installedImage", "")
	if installed_image.is_empty():
		return plate
	var installed_plate: Dictionary = plate.duplicate(true)
	installed_plate["regions"]["security"]["image"] = installed_image
	return installed_plate

func _on_zone_labels_toggle_pressed() -> void:
	_zone_labels_enabled = not _zone_labels_enabled
	_refresh(true)

func _on_debug_toggle_pressed() -> void:
	_debug_overlay_enabled = not _debug_overlay_enabled
	_refresh(true)

func _on_diorama_gui_input(event: InputEvent) -> void:
	if TouchInput.is_emulated_mouse(event):
		return
	var is_press: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) \
		or (event is InputEventScreenTouch and event.pressed)
	if not is_press:
		return

	var zone_id := _diorama.zone_at(event.position)
	if zone_id != "":
		_on_zone_tapped(zone_id)
func _on_zone_tapped(zone_id: String) -> void:
	match zone_id:
		"dial":
			Nav.go_to("hq_dial")
		"lab":
			Nav.go_to("hq_lab_bench")
		"security":
			if Home.has_pending_raid():
				Home.prepare_defend()
			else:
				Nav.go_to("hq_door")
		"rest":
			TimeSystem.do_rest()
		"rooms":
			Nav.go_to("hq_floorplan")
		"oreStore":
			Modal.open("hq_ore_readout")
		"gym":
			Modal.open("hq_gym")
