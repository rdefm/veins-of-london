# Render-signature guard: a screen builds a signature from only the state it
# reads and rebuilds only when it changes. changed() records the new signature.
class_name RenderGuard
extends RefCounted

var _last: String = "-"  # never a real signature, so the first check rebuilds


# True (and remembers it) when signature differs from the last accepted one.
func changed(signature: String) -> bool:
	if signature == _last:
		return false
	_last = signature
	return true


# Forces the next changed() to report true.
func invalidate() -> void:
	_last = "-"


# Signature of the named top-level state keys; an empty list means the whole
# state tree.
static func state_signature(keys: Array) -> String:
	var state: Dictionary = GameState.state
	if keys.is_empty():
		return str(state.hash())
	var parts: PackedStringArray = []
	for key in keys:
		parts.append(str(hash(state.get(key))))
	return "#".join(parts)
