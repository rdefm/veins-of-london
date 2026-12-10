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
