class_name SettingsApp
extends PhoneApp

const Preferences := preload("res://systems/preferences.gd")


func card_chrome() -> bool:
	return true


func state_slices() -> Array:
	return ["meta"]


func build(content: VBoxContainer) -> void:
	content.add_child(back_button())
	content.add_child(UI.heading("Settings"))
	var motion := CheckButton.new()
	motion.text = GameData.DAILY_CYCLE["reducedMotionLabel"]
	motion.button_pressed = GameState.state["meta"].get("reducedMotion", false)
	motion.toggled.connect(Preferences.set_reduced_motion)
	content.add_child(motion)
	var vibrate := CheckButton.new()
	vibrate.text = "Vibrate for alarms"
	vibrate.button_pressed = GameState.state["meta"].get("vibrationEnabled", true)
	vibrate.toggled.connect(Preferences.set_vibration_enabled)
	content.add_child(vibrate)
	var quick := CheckButton.new()
	quick.text = "Quick combat pacing"
	quick.button_pressed = CombatPacing.pacing_mode() == "quick"
	quick.toggled.connect(func(on: bool): CombatPacing.set_pacing_mode("quick" if on else "normal"))
	content.add_child(quick)
	if TimingLog.enabled():
		content.add_child(_build_rollover_timing_card())


func _build_rollover_timing_card() -> Control:
	var c := UI.card()
	var toggle := CheckButton.new()
	toggle.text = "Time day rollover"
	toggle.button_pressed = TimingLog.rollover_on
	toggle.toggled.connect(func(on: bool): TimingLog.rollover_on = on)
	c["content"].add_child(toggle)
	c["content"].add_child(UI.muted_label("%d rollovers timed." % TimingLog.rollovers.size()))
	c["content"].add_child(UI.button("Copy", func(): DisplayServer.clipboard_set(TimingLog.rollover_report())))
	c["content"].add_child(UI.button("Clear", func():
		TimingLog.rollovers.clear()
		refresh()
	))
	for run in TimingLog.rollovers:
		var line := UI.muted_label(TimingLog.rollover_text(run))
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c["content"].add_child(line)
	return c["panel"]
