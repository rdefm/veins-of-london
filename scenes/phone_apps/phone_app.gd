# Base for one phone app's view. scenes/screens/phone.gd's shell makes one
# instance per app id from PhoneAppRegistry, keeps it for the screen's
# lifetime (so per-app view state such as a selected tab survives a
# refresh), and calls build() into a freshly emptied content column on
# every refresh.
class_name PhoneApp
extends RefCounted

var shell: PhoneScreen


func build(_content: VBoxContainer) -> void:
	pass


# Called by the shell before every rebuild; an app that mounts a view
# outside the content column frees it here.
func teardown() -> void:
	pass


# Opened-app background override; null keeps the shared phone surface.
func surface_colour() -> Variant:
	return null


# True: the app takes the shared card theme (CardTheme) instead of the
# Phone-OS chrome pass; only loose surface text is re-coloured for the phone.
func card_chrome() -> bool:
	return false


func back_button() -> Control:
	return UI.button("‹ Back", func(): PhoneNav.go_home())


# Top-level state keys this app's view reads; the shell rebuilds it only when
# one of them (or phoneNav) changes. Empty: rebuild on any state change.
func state_slices() -> Array:
	return []


func refresh() -> void:
	shell._refresh(true)
