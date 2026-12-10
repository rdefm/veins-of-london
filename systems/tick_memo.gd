class_name TickMemo
extends RefCounted
# Per-pass memo for values that don't change while one system phase runs.
# Static, outside GameState.state (never saved or snapshotted). Keys are
# "<system>|<key>". get_or computes uncached while no scope is open, so
# callers outside a pass see live values. Load/Rewind call clear().

static var _open_scope: String = ""
static var _store: Dictionary = {}


static func open(scope: String) -> void:
	_store.clear()
	_open_scope = scope


static func close(scope: String) -> void:
	if _open_scope == scope:
		clear()


static func clear() -> void:
	_store.clear()
	_open_scope = ""


static func is_empty() -> bool:
	return _store.is_empty() and _open_scope == ""


static func get_or(key: String, fn: Callable) -> Variant:
	if _open_scope == "":
		return fn.call()
	if _store.has(key):
		return _store[key]
	var value: Variant = fn.call()
	_store[key] = value
	return value
