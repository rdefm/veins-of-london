class_name CombatStage
extends Panel

# Emitted on a tap landing on a StageSlot -- the screen decides what a tap
# means (fast-forward during playback vs. targeting otherwise,
# scenes/screens/combat_rounds.gd's _on_stage_subject_tapped()); this component
# never calls into systems itself.
signal subject_tapped(target: Dictionary)
# A press held PEEK_HOLD_SECONDS on a sprite, and its release.
signal subject_held(target: Dictionary)
signal subject_released
signal intro_finished

const PEEK_HOLD_SECONDS := 0.4

# The pixel stage -- backdrop, subject slots, keypose/attack/hit/ko
# one-shots, effect sheets and the art-independent juice layer (flash/
# shake/damage numbers). scenes/screens/combat_rounds.gd is the orchestrator:
# it decides *when* to call sync()/resolve_target_slot()/shake()/play_effect()
# as part of beat playback; this owns the node tree and
# how those calls actually render.
# docs/combat-animation-vision.md is authoritative for what's drawn here.
#
# Same off-tree-testable shape as DialWidget/TurnOrderStrip: no _ready()
# override (never fires in an off-tree .new()+_ready() harness), skeleton + animation
# loading happen lazily on first sync() instead.

const STAGE_WIDTH := 390.0
# The upper region's height at the 390×844 design viewport; used off-tree.
# In a live tree the screen sizes the stage to its region.
const STAGE_HEIGHT := 362.0
const STAGE_DEFAULT_FILL := Color(0.07, 0.07, 0.09)
const STUN_BOB_SHADER := preload("res://shaders/stun_bob.gdshader")
const VCR_PAUSE_SHADER := preload("res://shaders/vcr_pause.gdshader")
const VHS_REWIND_SHADER := preload("res://shaders/vhs_rewind.gdshader")
const BLACK_HOLE_PINCH_SHADER := preload("res://shaders/black_hole_pinch.gdshader")
# Every template pose the stage loads at build (_load_default_animations and
# the per-template idle/action loads).
const SPRITE_POSES := ["idle", "attack", "hit", "ko", "cast", "throw"]
# Receding staging (vision §2.2): friendlies near the viewer (lower, larger),
# enemies farther back (higher, smaller). Each group's front slot sits on the
# outer side; back slots step toward the stage centre, up and smaller.
# Heights/steps are ratios of the staging zone -- the band between the
# turn-order strip's clearance line (plus room for the selection arrow) and
# the stage floor; x anchors are ratios of the stage width.
const SLOT_ASPECT := 0.5
const SELECTION_ARROW_CLEARANCE := 14.0
const FLOOR_MARGIN_RATIO := 0.02
const FRIENDLY_FRONT_HEIGHT_RATIO := 0.62
const FRIENDLY_ANCHOR_X_RATIO := 0.26
const ENEMY_FRONT_HEIGHT_RATIO := 0.46
const ENEMY_FRONT_BOTTOM_RATIO := 0.62
const ENEMY_ANCHOR_X_RATIO := 0.74
const DEPTH_STEP_SIZE_SCALE := 0.88
const DEPTH_STEP_X_OF_WIDTH := 0.65
const DEPTH_STEP_Y_RATIO := 0.10
const DAMAGE_NUMBER_RISE_PX := 28.0
const DAMAGE_NUMBER_DURATION := 0.6
const SHAKE_MIN_PX := 3.0
const SHAKE_MAX_PX := 6.0
const SHAKE_FULL_FRACTION := 0.5
const ATTACK_KEYPOSE_COUNT := 3
const HIT_KEYPOSE_COUNT := 1
const KO_KEYPOSE_COUNT := 2
const THROW_KEYPOSE_COUNT := 2
const LUNGE_PX := 14.0
const RECOIL_PX := 8.0
const FALL_SINK_PX := 10.0
const FALL_ROTATION_DEG := 20.0
const FALL_ALPHA := 0.35
const CAST_RISE_PX := 6.0
# StageSlot.guard_marker values (the round fight's guard overlay).
const GUARD_MARKER_GUARDED := "guarded"
const GUARD_MARKER_OPEN := "open"
const GUARD_MARKER_SIZE := Vector2(24.0, 28.0)
const GUARD_MARKER_INSET := 4.0
const GUARD_MARKER_GUARDED_COLOUR := Color(0.4, 0.85, 1.0, 0.95)
const GUARD_MARKER_OPEN_COLOUR := Color(0.9, 0.9, 0.9, 0.75)
# The frozen fighter's pause icon: two bars and the actions-left count.
const PAUSE_ICON_BAR := Vector2(6, 18)
const PAUSE_ICON_GAP := 6.0
const PAUSE_ICON_TOP := 2.0
const PAUSE_ICON_FONT_SIZE := 10
const PAUSE_ICON_COLOUR := Color(0.55, 0.9, 1.0, 0.95)
const DAMAGE_NUMBER_FONT_SIZE := 16
const _PLACEHOLDER_PALETTE: Array[Color] = [
	Color(0.55, 0.33, 0.33),
	Color(0.33, 0.47, 0.55),
	Color(0.42, 0.52, 0.33),
	Color(0.48, 0.38, 0.58),
	Color(0.58, 0.48, 0.30),
	Color(0.33, 0.55, 0.50),
]


# An item-fx seconds value, halved under quick pacing.
static func fx_seconds(secs: float) -> float:
	return secs * 0.5 if CombatPacing.pacing_mode() == "quick" else secs


# data/combat_visuals.json itemFx.
static func item_fx() -> Dictionary:
	return GameData.COMBAT_VISUALS.get("itemFx", {})


# data/combat_visuals.json itemFx.beatFx.
static func beat_fx() -> Dictionary:
	return item_fx().get("beatFx", {})


# data/combat_visuals.json itemFx.powderFx.
static func powder_fx() -> Dictionary:
	return item_fx().get("powderFx", {})


# data/combat_visuals.json itemFx.stutterFx.
static func stutter_fx() -> Dictionary:
	return item_fx().get("stutterFx", {})


# data/combat_visuals.json itemFx.invisibleFx.
static func invisible_fx() -> Dictionary:
	return item_fx().get("invisibleFx", {})


# data/combat_visuals.json itemFx.removalFx.
static func removal_fx() -> Dictionary:
	return item_fx().get("removalFx", {})


# data/combat_visuals.json itemFx.healFx.
static func heal_fx() -> Dictionary:
	return item_fx().get("healFx", {})


# data/combat_visuals.json itemFx.panFx.<which> ("panic" or "rapture").
static func pan_fx(which: String) -> Dictionary:
	return item_fx().get("panFx", {}).get(which, {})


# data/combat_visuals.json itemFx.angerFx.
static func anger_fx() -> Dictionary:
	return item_fx().get("angerFx", {})


# data/combat_visuals.json itemFx.ladyFx.
static func lady_fx() -> Dictionary:
	return item_fx().get("ladyFx", {})


# data/combat_visuals.json itemFx.sightFx.
static func sight_fx() -> Dictionary:
	return item_fx().get("sightFx", {})


# data/combat_visuals.json effects.<key>.
static func effect_data(effect_key: String) -> Dictionary:
	return GameData.COMBAT_VISUALS.get("effects", {}).get(effect_key, {})


# An [r, g, b] data array as an opaque Color.
static func rgb(value: Array) -> Color:
	return Color(float(value[0]), float(value[1]), float(value[2])) if value.size() >= 3 else Color.WHITE


# Seconds between a multi-target unit's lands (halved under quick pacing).
static func multi_stagger() -> float:
	return fx_seconds(float(item_fx().get("multiStaggerSeconds", 0.0)))


# `colour` shifted toward itemFx.enemyPalette's grey-steel when `enemy`: an
# enemy-used item's palette (proposal §3.18).
static func steel(colour: Color, enemy: bool) -> Color:
	if not enemy:
		return colour
	var palette: Dictionary = item_fx().get("enemyPalette", {})
	var shifted := colour.lerp(rgb(palette.get("steelColour", [])), float(palette.get("shift", 0.0)))
	shifted.a = colour.a
	return shifted


static func reduced_motion() -> bool:
	return bool(GameState.state.get("meta", {}).get("reducedMotion", false))


# The stand-in land effect: an expanding, fading ring.
class RingFx extends Control:
	var radius: float = 0.0
	var colour: Color = Color.WHITE
	var line_width: float = 3.0

	func _draw() -> void:
		draw_arc(size / 2.0, maxf(radius, 0.5), 0.0, TAU, 32, colour, line_width)


class StageSlot extends Control:
	var combatant_name: String = ""
	var fill_color: Color = Color.WHITE
	var is_focused: bool = false
	var flash_alpha: float = 0.0
	var side: String = "player"
	var _mirror_extra: bool = false
	var _idle_frames: Array[Texture2D] = []
	var _idle_frame_index: int = 0
	var _sprite_rect: TextureRect
	var _idle_timer: Timer
	var _overlay: Control
	var _icon_row: StatusIconRow
	var _hit_keyposes: Array[Texture2D] = []
	var _hit_fps: float = 10.0
	var _ko_keyposes: Array[Texture2D] = []
	var _ko_fps: float = 12.0
	var _attack_keyposes: Array[Texture2D] = []
	var _attack_fps: float = 12.0
	var _attack_variants: Array = []
	var _cast_keyposes: Array[Texture2D] = []
	var _cast_fps: float = 10.0
	var _throw_keyposes: Array[Texture2D] = []
	var _throw_fps: float = 10.0
	class PoseStep:
		var texture: Texture2D
		var offset: Vector2
		var rotation_degrees: float
		var alpha: float
		func _init(p_texture: Texture2D, p_offset: Vector2 = Vector2.ZERO, p_rotation_degrees: float = 0.0, p_alpha: float = 1.0) -> void:
			texture = p_texture
			offset = p_offset
			rotation_degrees = p_rotation_degrees
			alpha = p_alpha
	var _one_shot_steps: Array[PoseStep] = []
	var _one_shot_index: int = 0
	var _one_shot_hold_last_frame: bool = false
	var _one_shot_timer: Timer
	var _ghost_rect: TextureRect
	# Holds the sprite at full-frame size, placed so the frame's visible
	# figure (_figure_box, frame px) fills the slot bottom-centred.
	var _figure_holder: Control
	var _figure_box: Rect2 = Rect2()
	var _run_tween: Tween
	var _run_fx_nodes: Array = []

	func _init() -> void:
		set_process(false)
		_figure_holder = Control.new()
		_figure_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_figure_holder)

		_sprite_rect = TextureRect.new()
		_sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sprite_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_sprite_rect.anchor_right = 1.0
		_sprite_rect.anchor_bottom = 1.0
		_sprite_rect.visible = false
		_figure_holder.add_child(_sprite_rect)

		_ghost_rect = TextureRect.new()
		_ghost_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ghost_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_ghost_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_ghost_rect.anchor_right = 1.0
		_ghost_rect.anchor_bottom = 1.0
		_ghost_rect.visible = false
		_ghost_rect.modulate.a = 0.0
		_figure_holder.add_child(_ghost_rect)

		_idle_timer = Timer.new()
		_idle_timer.one_shot = false
		_idle_timer.timeout.connect(_advance_idle_frame)
		add_child(_idle_timer)

		_one_shot_timer = Timer.new()
		_one_shot_timer.one_shot = false
		_one_shot_timer.timeout.connect(_advance_one_shot)
		add_child(_one_shot_timer)

		_overlay = Control.new()
		_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.anchor_right = 1.0
		_overlay.anchor_bottom = 1.0
		_overlay.draw.connect(_draw_overlay)
		add_child(_overlay)

		_icon_row = StatusIconRow.new()
		_icon_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon_row.anchor_right = 1.0
		_icon_row.anchor_bottom = 1.0
		add_child(_icon_row)
	func set_side(value: String) -> void:
		side = value
		_apply_flip()
	func set_mirror_extra(value: bool) -> void:
		_mirror_extra = value
		_apply_flip()

	func _apply_flip() -> void:
		_sprite_rect.flip_h = (side == "enemy") != _mirror_extra
		layout_figure()

	func set_figure_box(box: Rect2) -> void:
		_figure_box = box
		layout_figure()

	func layout_figure() -> void:
		_jitter_offset = Vector2.ZERO
		var frame_size: Vector2 = _sprite_rect.texture.get_size() if _sprite_rect.texture != null else Vector2.ZERO
		if not _figure_box.has_area() or not frame_size.x > 0.0:
			_figure_holder.position = Vector2.ZERO
			_figure_holder.size = size
			return
		var rect := figure_frame_rect(size, frame_size, _figure_box, _sprite_rect.flip_h)
		_figure_holder.position = rect.position
		_figure_holder.size = rect.size

	# Where a whole frame lands in slot space so its figure box fits the
	# slot (aspect kept), bottom-aligned and horizontally centred.
	static func figure_frame_rect(slot_size: Vector2, frame_size: Vector2, figure_box: Rect2, flipped: bool) -> Rect2:
		var fit: float = minf(slot_size.x / figure_box.size.x, slot_size.y / figure_box.size.y)
		var figure_x: float = frame_size.x - figure_box.end.x if flipped else figure_box.position.x
		var pos := Vector2(
			slot_size.x / 2.0 - (figure_x + figure_box.size.x / 2.0) * fit,
			slot_size.y - figure_box.end.y * fit,
		)
		return Rect2(pos, frame_size * fit)
	func _forward_dir() -> float:
		return -1.0 if side == "enemy" else 1.0

	func set_flash_alpha(value: float) -> void:
		flash_alpha = value
		_overlay.queue_redraw()
	func flash_hit() -> void:
		set_flash_alpha(1.0)
		if not is_inside_tree():
			return
		var tween := create_tween()
		tween.tween_method(set_flash_alpha, 1.0, 0.0, 0.18)
	func ghost_next_pose() -> void:
		if _attack_keyposes.is_empty():
			return
		_ghost_rect.texture = _attack_keyposes[0]
		_ghost_rect.position = Vector2.ZERO
		_ghost_rect.modulate.a = 0.0
		_ghost_rect.visible = true
		if not is_inside_tree():
			_ghost_rect.visible = false
			return
		var tween := create_tween()
		tween.tween_property(_ghost_rect, "modulate:a", 0.3, 0.08)
		tween.tween_interval(0.1)
		tween.tween_property(_ghost_rect, "modulate:a", 0.0, 0.12)
		tween.tween_callback(func(): _ghost_rect.visible = false)
	func set_idle_animation(frames: Array[Texture2D], fps: float) -> void:
		_idle_frames = frames
		_idle_frame_index = 0
		_idle_fps = fps
		_sprite_rect.visible = not frames.is_empty()
		_sprite_rect.texture = frames[0] if not frames.is_empty() else null
		if frames.size() >= 2 and fps > 0.0:
			_idle_timer.wait_time = 1.0 / (fps * _idle_speed)
			# Off-tree, the timer starts once it enters the tree.
			if _is_frozen_visual:
				_idle_timer.stop()
			elif _idle_timer.is_inside_tree():
				_idle_timer.start()
			else:
				_idle_timer.autostart = true
		else:
			_idle_timer.stop()
		_sync_freeze_prev_frame()
		queue_redraw()
	var _idle_fps: float = 0.0
	var _frozen_shader_material: ShaderMaterial
	var _is_frozen_visual: bool = false

	# Frozen: idle animation holds its frame under the VCR-pause shader.
	# `animate` plays the tape-stop in / play-snap out (beat playback only);
	# otherwise the state changes directly.
	func set_frozen_visual(value: bool, animate: bool = false) -> void:
		if value == _is_frozen_visual:
			return
		_is_frozen_visual = value
		_kill_freeze_tween()
		animate = animate and is_inside_tree()
		if value:
			if _frozen_shader_material == null:
				_frozen_shader_material = _build_freeze_material()
			_reset_freeze_transition()
			_sprite_rect.material = _frozen_shader_material
			_sync_freeze_prev_frame()
			_idle_timer.autostart = false
			_idle_timer.stop()
			if animate:
				var fx := _freeze_fx()
				var secs: float = _freeze_seconds("tapeStopSeconds")
				if secs > 0.0:
					_freeze_tween = create_tween()
					_freeze_tween.tween_method(_set_freeze_smear, float(fx.get("tapeStopSmear", 0.0)), 0.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			var secs: float = _freeze_seconds("playSnapSeconds")
			if animate and secs > 0.0 and _frozen_shader_material != null and _sprite_rect.material == _frozen_shader_material:
				var jolt: float = float(_freeze_fx().get("playSnapJoltPx", 0.0))
				_freeze_tween = create_tween()
				_freeze_tween.tween_method(func(p: float): _set_freeze_snap(p, jolt), 0.0, 1.0, secs)
				_freeze_tween.tween_callback(_end_frozen_visual)
			else:
				_end_frozen_visual()

	# KO while frozen: the effect clears at once, no play-snap.
	func clear_frozen_instant() -> void:
		_is_frozen_visual = false
		_kill_freeze_tween()
		_end_frozen_visual()

	func _end_frozen_visual() -> void:
		_reset_freeze_transition()
		_sprite_rect.material = _stun_material if _is_stunned_visual else null
		if _idle_frames.size() >= 2 and _idle_fps > 0.0 and _idle_timer.is_inside_tree():
			_idle_timer.start()

	var _stun_material: ShaderMaterial
	var _is_stunned_visual: bool = false

	# Lost actions that aren't a freeze: the head-bob. A frozen sprite keeps the
	# VCR look; the bob takes over when the freeze ends.
	func set_stunned_visual(value: bool) -> void:
		if value == _is_stunned_visual:
			return
		_is_stunned_visual = value
		if value and _stun_material == null:
			_stun_material = _build_stun_material()
		if _is_frozen_visual or (_frozen_shader_material != null and _sprite_rect.material == _frozen_shader_material):
			return
		_sprite_rect.material = _stun_material if value else null

	static func _build_stun_material() -> ShaderMaterial:
		var fx_data: Dictionary = CombatStage.removal_fx().get("stun", {})
		var mat := ShaderMaterial.new()
		mat.shader = STUN_BOB_SHADER
		mat.set_shader_parameter("shear_px", float(fx_data.get("shearPx", 3.0)))
		mat.set_shader_parameter("period", maxf(CombatStage.fx_seconds(float(fx_data.get("bobSeconds", 0.8))), 0.05))
		return mat

	var _freeze_tween: Tween

	func _kill_freeze_tween() -> void:
		if _freeze_tween != null and _freeze_tween.is_valid():
			_freeze_tween.kill()
		_freeze_tween = null

	func _reset_freeze_transition() -> void:
		if _frozen_shader_material == null:
			return
		_frozen_shader_material.set_shader_parameter("smear", 0.0)
		_frozen_shader_material.set_shader_parameter("snap_progress", -1.0)
		_frozen_shader_material.set_shader_parameter("jolt_px", 0.0)

	func _set_freeze_smear(value: float) -> void:
		_frozen_shader_material.set_shader_parameter("smear", value)

	# The jolt kicks in the sweep's first half and settles.
	func _set_freeze_snap(progress: float, jolt: float) -> void:
		_frozen_shader_material.set_shader_parameter("snap_progress", progress)
		_frozen_shader_material.set_shader_parameter("jolt_px", jolt * sin(progress * PI) * (1.0 if progress < 0.5 else -0.5))

	static func _freeze_fx() -> Dictionary:
		return GameData.COMBAT_VISUALS.get("pacing", {}).get("freezeFx", {})

	# A freezeFx duration, halved under quick pacing.
	static func _freeze_seconds(key: String) -> float:
		var secs: float = float(_freeze_fx().get(key, 0.0))
		return secs * 0.5 if CombatPacing.pacing_mode() == "quick" else secs

	static func _build_freeze_material() -> ShaderMaterial:
		var fx_data: Dictionary = GameData.COMBAT_VISUALS.get("pacing", {}).get("freezeFx", {})
		var mat := ShaderMaterial.new()
		mat.shader = VCR_PAUSE_SHADER
		for pair in [["shiverPx", "shiver_px"], ["shiverHz", "shiver_hz"], ["flickerEvery", "flicker_every"], ["bandPeriod", "band_period"], ["bandHeight", "band_height"], ["bandShearPx", "band_shear_px"], ["bandBrighten", "band_brighten"], ["bandNoise", "band_noise"], ["desaturate", "desaturate"], ["scanlineStrength", "scanline_strength"], ["scanlinePeriodPx", "scanline_period_px"]]:
			if fx_data.has(pair[0]):
				mat.set_shader_parameter(pair[1], float(fx_data[pair[0]]))
		return mat

	func _sync_freeze_prev_frame() -> void:
		if _frozen_shader_material == null:
			return
		var prev: Texture2D = _sprite_rect.texture
		if _idle_frames.size() >= 2:
			prev = _idle_frames[(_idle_frame_index - 1 + _idle_frames.size()) % _idle_frames.size()]
		_frozen_shader_material.set_shader_parameter("prev_tex", prev)
	func _advance_idle_frame() -> void:
		if _idle_frames.size() < 2 or not _one_shot_steps.is_empty():
			return
		_idle_frame_index = (_idle_frame_index + 1) % _idle_frames.size()
		_sprite_rect.texture = _idle_frames[_idle_frame_index]
	func set_attack_animation(frames: Array[Texture2D], fps: float) -> void:
		_attack_keyposes = frames
		_attack_fps = fps

	func set_hit_animation(frames: Array[Texture2D], fps: float) -> void:
		_hit_keyposes = frames
		_hit_fps = fps

	func set_ko_animation(frames: Array[Texture2D], fps: float) -> void:
		_ko_keyposes = frames
		_ko_fps = fps

	func set_cast_animation(frames: Array[Texture2D], fps: float) -> void:
		_cast_keyposes = frames
		_cast_fps = fps
	func set_throw_animation(frames: Array[Texture2D], fps: float) -> void:
		_throw_keyposes = frames
		_throw_fps = fps
	# Alternative attack poses; play_attack() picks one at random per swing.
	func set_attack_variants(variants: Array) -> void:
		_attack_variants = variants

	func play_attack() -> void:
		var keyposes: Array[Texture2D] = _attack_keyposes
		var fps: float = _attack_fps
		if not _attack_variants.is_empty():
			var variant: Dictionary = _attack_variants[randi_range(0, _attack_variants.size() - 1)]
			keyposes = variant["frames"]
			fps = variant["fps"]
		if keyposes.is_empty():
			return
		var fwd: float = _forward_dir()
		var windup: Texture2D = keyposes[0]
		var strike: Texture2D = keyposes[mini(1, keyposes.size() - 1)]
		var recover: Texture2D = keyposes[mini(2, keyposes.size() - 1)]
		var steps: Array[PoseStep] = [
			PoseStep.new(windup, Vector2.ZERO),
			PoseStep.new(strike, Vector2(CombatStage.LUNGE_PX * fwd, 0.0)),
			PoseStep.new(recover, Vector2.ZERO),
		]
		_spawn_powder_trail()
		_start_one_shot(steps, fps, false)
	func play_hit() -> void:
		if _hit_keyposes.is_empty():
			return
		var fwd: float = _forward_dir()
		var pose: Texture2D = _hit_keyposes[0]
		var steps: Array[PoseStep] = [
			PoseStep.new(pose, Vector2(-CombatStage.RECOIL_PX * fwd, 0.0)),
			PoseStep.new(pose, Vector2.ZERO),
		]
		_start_one_shot(steps, _hit_fps, false)
	func play_ko() -> void:
		set_stunned_visual(false)
		clear_frozen_instant()
		set_powder_linger(false)
		clear_pan_state()
		_start_one_shot(_ko_fall_steps(), _ko_fps, true)
	# A KO played backwards: up from the fall, back to idle.
	func play_get_up() -> void:
		var steps := _ko_fall_steps()
		steps.reverse()
		_start_one_shot(steps, _ko_fps, false)
	# Holds the KO's fallen pose at once, for a Rewind to get up from.
	func hold_fallen() -> void:
		var steps := _ko_fall_steps()
		if steps.is_empty():
			return
		var held: Array[PoseStep] = [steps[-1], steps[-1]]
		_start_one_shot(held, _ko_fps, true)
	# The KO's keyposes: standing, then fallen (sunk, tipped, faded); [] with
	# no KO sheet.
	func _ko_fall_steps() -> Array[PoseStep]:
		if _ko_keyposes.is_empty():
			return []
		var pose1: Texture2D = _ko_keyposes[0]
		var pose2: Texture2D = _ko_keyposes[mini(1, _ko_keyposes.size() - 1)]
		return [
			PoseStep.new(pose1, Vector2.ZERO),
			PoseStep.new(pose2, Vector2(0.0, CombatStage.FALL_SINK_PX), CombatStage.FALL_ROTATION_DEG, CombatStage.FALL_ALPHA),
		]
	# Dial cast: hold the cast pose with a slight rise.
	func play_cast() -> void:
		if _cast_keyposes.is_empty():
			return
		var pose: Texture2D = _cast_keyposes[0]
		var steps: Array[PoseStep] = [
			PoseStep.new(pose, Vector2(0.0, -CombatStage.CAST_RISE_PX)),
			PoseStep.new(pose, Vector2.ZERO),
		]
		_start_one_shot(steps, _cast_fps, false)
	# Thrown bag item: wind-up in place, release with a small forward push.
	func play_throw() -> void:
		if _throw_keyposes.is_empty():
			return
		var windup: Texture2D = _throw_keyposes[0]
		var release: Texture2D = _throw_keyposes[mini(1, _throw_keyposes.size() - 1)]
		var steps: Array[PoseStep] = [
			PoseStep.new(windup, Vector2.ZERO),
			PoseStep.new(release, Vector2(CombatStage.LUNGE_PX * 0.5 * _forward_dir(), 0.0)),
		]
		_spawn_powder_trail()
		_start_one_shot(steps, _throw_fps, false)
	# Seconds left in the running one-shot (0 when none is playing).
	func one_shot_remaining() -> float:
		if _one_shot_steps.is_empty() or _one_shot_timer.is_stopped():
			return 0.0
		return float(_one_shot_steps.size() - _one_shot_index - 1) * _one_shot_timer.wait_time + _one_shot_timer.time_left
	func _new_overlay_rect(z: int) -> TextureRect:
		var rect := TextureRect.new()
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.z_index = z
		return rect

	func spawn_afterimage(alpha: float = 0.45, fade: float = 0.22) -> void:
		if _sprite_rect.texture == null or not is_inside_tree():
			return
		var ghost := _new_overlay_rect(-1)
		ghost.texture = _sprite_rect.texture
		ghost.size = _figure_holder.size
		ghost.position = _sprite_rect.position
		ghost.flip_h = _sprite_rect.flip_h
		ghost.modulate = Color(1.0, 1.0, 1.0, alpha)
		_figure_holder.add_child(ghost)
		var tween := create_tween()
		tween.tween_property(ghost, "modulate:a", 0.0, fade)
		tween.tween_callback(ghost.queue_free)

	var _powder_on: bool = false
	var _idle_speed: float = 1.0
	var _idle_speed_tween: Tween

	func _set_idle_speed(value: float) -> void:
		_idle_speed = value
		if _idle_fps > 0.0 and _idle_frames.size() >= 2:
			_idle_timer.wait_time = 1.0 / (_idle_fps * _idle_speed)

	# While Enhancement Powder holds: idle at powderFx.idleSpeed and a trail behind each
	# lunge/throw. Off eases the idle back with a tiny puff when `animate`, else sets it outright.
	func set_powder_linger(on: bool, animate: bool = false) -> void:
		if on == _powder_on:
			return
		_powder_on = on
		if _idle_speed_tween != null:
			_idle_speed_tween.kill()
		var fx := CombatStage.powder_fx()
		var fast: float = float(fx.get("idleSpeed", 1.0))
		var ease_secs := CombatStage.fx_seconds(float(fx.get("exitSeconds", 0.0)))
		if on:
			_set_idle_speed(fast)
		elif not animate or CombatStage.reduced_motion() or ease_secs <= 0.0 or not is_inside_tree():
			_set_idle_speed(_resting_idle_speed())
		else:
			_idle_speed_tween = create_tween()
			_idle_speed_tween.tween_method(_set_idle_speed, fast, 1.0, ease_secs)
			_spawn_dust_puff(int(fx.get("exitCount", 0)))

	var _panic_on: bool = false
	var _rapture_on: bool = false
	var _jitter_timer: Timer
	var _jitter_offset := Vector2.ZERO
	var _sway_tween: Tween
	var _pan_pose_tween: Tween

	func _resting_idle_speed() -> float:
		if _rapture_on:
			return float(CombatStage.pan_fx("rapture").get("idleSpeed", 1.0))
		return float(CombatStage.powder_fx().get("idleSpeed", 1.0)) if _powder_on else 1.0

	# The figure's tint while a Pan status holds: Panic greyed, Rapture warm pink.
	func _refresh_pan_tint() -> void:
		var tint := Color.WHITE
		if _panic_on:
			tint = Color.WHITE.lerp(Color(0.55, 0.55, 0.55), float(CombatStage.pan_fx("panic").get("desaturate", 0.0)))
		elif _rapture_on:
			var fx := CombatStage.pan_fx("rapture")
			tint = Color.WHITE.lerp(CombatStage.rgb(fx.get("tint", [])), float(fx.get("tintMix", 0.0)))
		tint.a = _invisible_alpha * _blink_alpha
		_figure_holder.modulate = tint

	var _blink_alpha: float = 1.0
	var _blink_tween: Tween
	var _blink_timer: SceneTreeTimer

	func _set_blink_alpha(value: float) -> void:
		_blink_alpha = value
		_refresh_pan_tint()

	# Stutter: blink out, reappear at `offset` (the figure's shift to behind its
	# target), Strike, blink back. Instant cuts under reduced motion.
	func play_stutter(offset: Vector2) -> void:
		reset_stutter()
		if not is_inside_tree():
			return
		var fx := CombatStage.stutter_fx()
		var blink := CombatStage.fx_seconds(float(fx.get("blinkSeconds", 0.0)))
		var hold := CombatStage.fx_seconds(float(fx.get("strikeHoldSeconds", 0.0)))
		if CombatStage.reduced_motion() or blink <= 0.0:
			_figure_holder.position = offset
			play_attack()
			_blink_timer = get_tree().create_timer(hold)
			_blink_timer.timeout.connect(func(): _figure_holder.position = Vector2.ZERO)
			return
		_blink_tween = create_tween()
		_blink_tween.tween_method(_set_blink_alpha, 1.0, 0.0, blink)
		_blink_tween.tween_callback(func(): _figure_holder.position = offset)
		_blink_tween.tween_method(_set_blink_alpha, 0.0, 1.0, blink)
		_blink_tween.tween_callback(play_attack)
		_blink_tween.tween_interval(hold)
		_blink_tween.tween_method(_set_blink_alpha, 1.0, 0.0, blink)
		_blink_tween.tween_callback(func(): _figure_holder.position = Vector2.ZERO)
		_blink_tween.tween_method(_set_blink_alpha, 0.0, 1.0, blink)

	# Drops any Stutter in flight: figure home, fully visible.
	func reset_stutter() -> void:
		if _blink_tween != null:
			_blink_tween.kill()
		_figure_holder.position = Vector2.ZERO
		_set_blink_alpha(1.0)

	var _invisible_on: bool = false
	var _invisible_alpha: float = 1.0
	var _invisible_tween: Tween

	func _set_invisible_alpha(value: float) -> void:
		_invisible_alpha = value
		_refresh_pan_tint()

	# While Invisibility holds the figure sits at invisibleFx.alpha; fades in
	# and out over fadeSeconds when `animate`, else changes at once (always
	# under reduced motion).
	func set_invisible_visual(on: bool, animate: bool = false) -> void:
		if on == _invisible_on:
			return
		_invisible_on = on
		if _invisible_tween != null:
			_invisible_tween.kill()
		var fx := CombatStage.invisible_fx()
		var goal: float = float(fx.get("alpha", 0.35)) if on else 1.0
		var secs := CombatStage.fx_seconds(float(fx.get("fadeSeconds", 0.0)))
		if not animate or CombatStage.reduced_motion() or secs <= 0.0 or not is_inside_tree():
			_set_invisible_alpha(goal)
			return
		_invisible_tween = create_tween()
		_invisible_tween.tween_method(_set_invisible_alpha, _invisible_alpha, goal, secs)

	# While Panic holds: a jitterPx offset flicking at jitterHz and a greyed tint.
	func set_panic_linger(on: bool) -> void:
		if on == _panic_on:
			return
		_panic_on = on
		_refresh_pan_tint()
		if _jitter_timer != null:
			_jitter_timer.stop()
		_clear_jitter()
		if not on or CombatStage.reduced_motion():
			return
		if _jitter_timer == null:
			_jitter_timer = Timer.new()
			_jitter_timer.timeout.connect(_jitter_step)
			add_child(_jitter_timer)
		_jitter_timer.wait_time = 1.0 / maxf(float(CombatStage.pan_fx("panic").get("jitterHz", 12.0)), 1.0)
		if _jitter_timer.is_inside_tree():
			_jitter_timer.start()
		else:
			_jitter_timer.autostart = true

	func _jitter_step() -> void:
		if _run_tween != null and _run_tween.is_valid():
			return
		var px: float = float(CombatStage.pan_fx("panic").get("jitterPx", 0.0))
		_figure_holder.position -= _jitter_offset
		_jitter_offset = Vector2(float(randi_range(-1, 1)), float(randi_range(-1, 1))) * px
		_figure_holder.position += _jitter_offset

	func _clear_jitter() -> void:
		_figure_holder.position -= _jitter_offset
		_jitter_offset = Vector2.ZERO

	# While Pan's Rapture holds: idle at half speed, a slow sway about the feet and a warm tint.
	func set_rapture_linger(on: bool) -> void:
		if on == _rapture_on:
			return
		_rapture_on = on
		_refresh_pan_tint()
		_kill_pan_tween(_sway_tween)
		_figure_holder.rotation_degrees = 0.0
		_set_idle_speed(_resting_idle_speed())
		if on:
			_start_sway()

	func _start_sway() -> void:
		if CombatStage.reduced_motion() or not is_inside_tree():
			return
		var fx := CombatStage.pan_fx("rapture")
		_figure_holder.pivot_offset = Vector2(_figure_holder.size.x / 2.0, _figure_holder.size.y)
		var degrees: float = float(fx.get("swayDegrees", 0.0))
		_sway_tween = create_tween().set_loops()
		_sway_tween.tween_method(func(t: float) -> void: _figure_holder.rotation_degrees = degrees * sin(t * TAU), 0.0, 1.0, maxf(float(fx.get("swaySeconds", 1.5)), 0.1))

	func _kill_pan_tween(tween: Tween) -> void:
		if tween != null and tween.is_valid():
			tween.kill()

	# A KO or Rewind restore: lingers and pan poses end outright.
	func clear_pan_state() -> void:
		set_panic_linger(false)
		set_rapture_linger(false)
		set_anger_state("", false, false)
		_kill_pan_tween(_pan_pose_tween)
		_figure_holder.scale = Vector2.ONE

	var _anger_phase: String = ""
	var _anger_furious: bool = false
	var _anger_rim: TextureRect
	var _anger_pulse_tween: Tween
	var _anger_scale_tween: Tween
	var _anger_steam_tween: Tween
	var _anger_slump: float = 0.0
	var _anger_flash_alpha: float = 0.0

	func _process(_delta: float) -> void:
		if _anger_rim != null and _sprite_rect.texture != null:
			_anger_rim.texture = _sprite_rect.texture
			_anger_rim.position = _sprite_rect.position
			_anger_rim.flip_h = _sprite_rect.flip_h

	# Panger/Pandemonium's phase on the sprite: "hot" (red pulsing rim, scale up),
	# "cold" (bruise-purple rim, scale down, a slump) or "" (calm). `animate` plays the
	# flip squash and the calm fade; otherwise the look is set outright.
	func set_anger_state(phase: String, furious: bool, animate: bool) -> void:
		var was := _anger_phase
		var flipped := was != "" and phase != "" and was != phase
		_anger_furious = furious and phase != ""
		_refresh_steam()
		if phase == was:
			return
		_anger_phase = phase
		_kill_pan_tween(_anger_pulse_tween)
		_kill_pan_tween(_anger_scale_tween)
		var fx := CombatStage.anger_fx()
		var moving := not CombatStage.reduced_motion()
		var animated := animate and is_inside_tree() and moving
		if phase == "":
			var calm := CombatStage.fx_seconds(float(fx.get("calmSeconds", 0.0)))
			if animate and is_inside_tree() and calm > 0.0:
				_fade_anger_rim(calm)
			else:
				_free_anger_rim()
			_ease_anger_pose(1.0, 0.0, calm if animated else 0.0)
			return
		if _anger_rim == null:
			_build_anger_rim()
		_anger_rim.modulate = CombatStage.rgb(fx.get("hotRim" if phase == "hot" else "coldRim", []))
		_anger_rim.modulate.a = float(fx.get("rimAlpha", 0.5))
		var pct := float(fx.get("scalePct", 0.0)) / 100.0 if moving else 0.0
		var target_scale := 1.0 + (pct if phase == "hot" else -pct)
		var slump := float(fx.get("slumpPx", 0.0)) if phase == "cold" and moving else 0.0
		if flipped and animated:
			_play_anger_flip(target_scale, slump)
		else:
			_ease_anger_pose(target_scale, slump, 0.0)
		if phase == "hot" and moving and is_inside_tree():
			_start_anger_pulse()

	func _build_anger_rim() -> void:
		_anger_rim = _new_overlay_rect(5)
		_anger_rim.texture = _sprite_rect.texture
		_anger_rim.size = _figure_holder.size
		_anger_rim.position = _sprite_rect.position
		_anger_rim.flip_h = _sprite_rect.flip_h
		_figure_holder.add_child(_anger_rim)
		set_process(true)

	func _free_anger_rim() -> void:
		if _anger_rim != null:
			_anger_rim.queue_free()
			_anger_rim = null
		set_process(false)

	func _fade_anger_rim(seconds: float) -> void:
		var rim := _anger_rim
		_anger_rim = null
		set_process(false)
		if rim == null:
			return
		var tween := rim.create_tween()
		tween.tween_property(rim, "modulate:a", 0.0, seconds)
		tween.tween_callback(rim.queue_free)

	func _start_anger_pulse() -> void:
		var fx := CombatStage.anger_fx()
		var peak := float(fx.get("rimAlpha", 0.5))
		var low := peak * float(fx.get("pulseLowFraction", 0.5))
		var rim := _anger_rim
		_anger_pulse_tween = create_tween().set_loops()
		_anger_pulse_tween.tween_method(func(t: float) -> void: rim.modulate.a = lerpf(low, peak, 0.5 + 0.5 * sin(t * TAU)), 0.0, 1.0, maxf(float(fx.get("pulseSeconds", 1.0)), 0.1))

	# Scale about the feet and the slump offset, eased over `seconds` (0 = outright).
	func _ease_anger_pose(target_scale: float, slump: float, seconds: float) -> void:
		_figure_holder.pivot_offset = Vector2(_figure_holder.size.x / 2.0, _figure_holder.size.y)
		var from_slump := _anger_slump
		_anger_slump = slump
		_figure_holder.position.y += slump - from_slump
		if seconds <= 0.0:
			_figure_holder.scale = Vector2.ONE * target_scale
			return
		var from_scale := _figure_holder.scale.y
		_anger_scale_tween = create_tween()
		_anger_scale_tween.tween_method(func(t: float) -> void: _figure_holder.scale = Vector2.ONE * lerpf(from_scale, target_scale, t), 0.0, 1.0, seconds)

	# The phase flip: a one-frame squash as the rim colour swaps, then the new scale.
	func _play_anger_flip(target_scale: float, slump: float) -> void:
		var fx := CombatStage.anger_fx()
		var squash := float(fx.get("flipSquashPct", 0.0)) / 100.0
		var secs := CombatStage.fx_seconds(float(fx.get("flipSeconds", 0.0)))
		_figure_holder.pivot_offset = Vector2(_figure_holder.size.x / 2.0, _figure_holder.size.y)
		_figure_holder.position.y += slump - _anger_slump
		_anger_slump = slump
		_figure_holder.scale = Vector2(1.0 + squash, 1.0 - squash)
		_anger_scale_tween = create_tween()
		_anger_scale_tween.tween_interval(secs)
		_anger_scale_tween.tween_callback(func(): _figure_holder.scale = Vector2.ONE * target_scale)

	func _refresh_steam() -> void:
		var wanted := _anger_furious and not CombatStage.reduced_motion() and is_inside_tree()
		if not wanted:
			_kill_pan_tween(_anger_steam_tween)
			_anger_steam_tween = null
			return
		if _anger_steam_tween != null and _anger_steam_tween.is_valid():
			return
		var interval := maxf(CombatStage.fx_seconds(float(CombatStage.anger_fx().get("steamIntervalSeconds", 0.5))), 0.05)
		_anger_steam_tween = create_tween().set_loops()
		_anger_steam_tween.tween_callback(_spawn_steam_wisp)
		_anger_steam_tween.tween_interval(interval)

	# One wisp lifting from above the head, fading as it rises.
	func _spawn_steam_wisp() -> void:
		var fx := CombatStage.anger_fx()
		var speck := float(fx.get("wispSizePx", 3.0))
		var rise_secs := CombatStage.fx_seconds(float(fx.get("riseSeconds", 0.0)))
		if rise_secs <= 0.0:
			return
		var wisp := ColorRect.new()
		wisp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wisp.color = CombatStage.rgb(fx.get("steamColour", []))
		wisp.size = Vector2.ONE * speck
		wisp.z_index = 6
		wisp.position = Vector2(size.x / 2.0 - speck / 2.0 + float(randi_range(-2, 2)), size.y * float(fx.get("headFraction", 0.1)))
		add_child(wisp)
		var tween := wisp.create_tween().set_parallel(true)
		wisp.modulate.a = float(fx.get("steamAlpha", 0.6))
		tween.tween_property(wisp, "position:y", wisp.position.y - float(fx.get("risePx", 0.0)), rise_secs)
		tween.tween_property(wisp, "modulate:a", 0.0, rise_secs).set_ease(Tween.EASE_IN)
		tween.finished.connect(wisp.queue_free)

	# Panger/Pandemonium land: the sprite flashes deep red twice (none under reduced motion).
	func play_anger_land() -> void:
		var fx := CombatStage.anger_fx()
		var flash := CombatStage.fx_seconds(float(fx.get("landFlashSeconds", 0.0)))
		var gap := CombatStage.fx_seconds(float(fx.get("landGapSeconds", 0.0)))
		if flash <= 0.0 or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var peak := float(fx.get("landAlpha", 0.6))
		var tween := create_tween()
		for i in range(2):
			tween.tween_method(_set_anger_flash, peak, 0.0, flash)
			if i == 0:
				tween.tween_interval(gap)

	func _set_anger_flash(value: float) -> void:
		_anger_flash_alpha = value
		_overlay.queue_redraw()

	# Panic's cower beat: squash squashPct down and shudder for cowerSeconds.
	func play_cower() -> void:
		if not is_inside_tree():
			return
		var fx := CombatStage.pan_fx("panic")
		var secs := CombatStage.fx_seconds(float(fx.get("cowerSeconds", 0.0)))
		if secs <= 0.0:
			return
		_kill_pan_tween(_pan_pose_tween)
		_figure_holder.pivot_offset = Vector2(_figure_holder.size.x / 2.0, _figure_holder.size.y)
		var squash: float = 1.0 - float(fx.get("squashPct", 0.0)) / 100.0
		var shudder: float = 0.0 if CombatStage.reduced_motion() else float(fx.get("shudderPct", 0.0)) / 100.0
		var hz: float = float(fx.get("shudderHz", 0.0))
		_pan_pose_tween = create_tween()
		_pan_pose_tween.tween_method(func(t: float) -> void: _figure_holder.scale = Vector2(1.0 + shudder * sin(t * secs * hz * TAU), squash), 0.0, 1.0, secs)
		_pan_pose_tween.tween_callback(func(): _figure_holder.scale = Vector2.ONE)

	# Rapture land: a soft pink bloom of the sprite, in and out (none under reduced motion).
	func play_rapture_bloom() -> void:
		var fx := CombatStage.pan_fx("rapture")
		var secs := CombatStage.fx_seconds(float(fx.get("bloomSeconds", 0.0)))
		if secs <= 0.0 or CombatStage.reduced_motion() or not is_inside_tree() or _sprite_rect.texture == null:
			return
		var bloom := _new_overlay_rect(5)
		bloom.texture = _sprite_rect.texture
		bloom.size = _figure_holder.size
		bloom.position = _sprite_rect.position
		bloom.flip_h = _sprite_rect.flip_h
		var tint := CombatStage.rgb(fx.get("tint", []))
		tint.a = 0.0
		bloom.modulate = tint
		_figure_holder.add_child(bloom)
		var peak: float = float(fx.get("bloomAlpha", 0.0))
		var tween := bloom.create_tween()
		tween.tween_method(func(t: float) -> void: bloom.modulate.a = sin(t * PI) * peak, 0.0, 1.0, secs)
		tween.tween_callback(bloom.queue_free)

	# Rapture's enraptured beat: the sway holds at peak lean while pink motes rise.
	func play_enraptured() -> void:
		if not is_inside_tree() or CombatStage.reduced_motion():
			return
		var fx := CombatStage.pan_fx("rapture")
		_spawn_motes(fx)
		if not _rapture_on:
			return
		_kill_pan_tween(_sway_tween)
		var secs := CombatStage.fx_seconds(float(fx.get("holdSeconds", 0.0)))
		var degrees: float = float(fx.get("swayDegrees", 0.0))
		_sway_tween = create_tween()
		_sway_tween.tween_property(_figure_holder, "rotation_degrees", degrees, secs * 0.2)
		_sway_tween.tween_interval(secs * 0.8)
		_sway_tween.tween_property(_figure_holder, "rotation_degrees", 0.0, secs * 0.2)
		_sway_tween.tween_callback(_start_sway)

	# Specks rising from the feet: count, sizePx, risePx over riseSeconds, spreadPx apart, colours cycling.
	func _spawn_motes(fx: Dictionary) -> void:
		var count: int = int(fx.get("moteCount", 0))
		var speck: float = float(fx.get("moteSizePx", 3.0))
		var rise_secs := CombatStage.fx_seconds(float(fx.get("moteRiseSeconds", 0.0)))
		if count <= 0 or rise_secs <= 0.0:
			return
		var colours: Array = fx.get("moteColours", [[1.0, 1.0, 1.0]])
		for i in range(count):
			var mote := ColorRect.new()
			mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mote.color = CombatStage.rgb(colours[i % colours.size()])
			mote.size = Vector2.ONE * speck
			mote.z_index = 6
			mote.position = Vector2(size.x / 2.0 + (float(i) - float(count - 1) / 2.0) * float(fx.get("moteSpreadPx", 0.0)) - speck / 2.0, size.y - speck)
			add_child(mote)
			var stagger: float = rise_secs * 0.4 * float(i) / float(count)
			var tween := mote.create_tween().set_parallel(true)
			tween.tween_property(mote, "position:y", mote.position.y - float(fx.get("moteRisePx", 0.0)), rise_secs).set_delay(stagger)
			tween.tween_property(mote, "modulate:a", 0.0, rise_secs).set_delay(stagger).set_ease(Tween.EASE_IN)
			tween.finished.connect(mote.queue_free)

	# Powder launch: a dust puff at head height and one afterimage peeling off.
	func play_powder_launch() -> void:
		if CombatStage.reduced_motion():
			return
		var fx := CombatStage.powder_fx()
		_spawn_dust_puff(int(fx.get("puffCount", 0)))
		spawn_afterimage(float(fx.get("launchAfterimageAlpha", 0.45)))

	func _spawn_dust_puff(count: int) -> void:
		if count <= 0 or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var fx := CombatStage.powder_fx()
		var speck: float = float(fx.get("puffSizePx", 3.0))
		var secs := CombatStage.fx_seconds(float(fx.get("puffSeconds", 0.0)))
		var colours: Array = fx.get("puffColours", [[1.0, 1.0, 1.0]])
		for i in range(count):
			var puff := ColorRect.new()
			puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
			puff.color = CombatStage.rgb(colours[i % colours.size()])
			puff.size = Vector2.ONE * speck
			puff.z_index = 6
			puff.position = Vector2(size.x / 2.0 + (float(i) - float(count - 1) / 2.0) * float(fx.get("puffSpreadPx", 0.0)) - speck / 2.0, size.y * float(fx.get("headFraction", 0.25)))
			add_child(puff)
			var tween := puff.create_tween().set_parallel(true)
			tween.tween_property(puff, "position:y", puff.position.y - float(fx.get("puffRisePx", 0.0)), secs)
			tween.tween_property(puff, "modulate:a", 0.0, secs)
			tween.finished.connect(puff.queue_free)

	# The Powder trail behind a lunge or throw: trailCount ghosts, trailGapSeconds apart.
	func _spawn_powder_trail() -> void:
		if not _powder_on or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var fx := CombatStage.powder_fx()
		var alpha: float = float(fx.get("trailAlpha", 0.25))
		var fade := CombatStage.fx_seconds(float(fx.get("trailFadeSeconds", 0.22)))
		var gap := CombatStage.fx_seconds(float(fx.get("trailGapSeconds", 0.0)))
		var count: int = int(fx.get("trailCount", 0))
		if count > 0:
			spawn_afterimage(alpha, fade)
		if count < 2:
			return
		var tween := create_tween()
		for i in range(count - 1):
			tween.tween_interval(gap)
			tween.tween_callback(spawn_afterimage.bind(alpha, fade))

	# Healing Burst land: gold and cyan motes rise from the feet and a gold rim
	# pulses once on the sprite (the pulse drops under reduced motion); an
	# `enemy`-used one takes the steel-shifted palette.
	func play_heal_burst(enemy: bool = false) -> void:
		if not is_inside_tree():
			return
		_spawn_heal_motes(false, enemy)
		var fx := CombatStage.heal_fx()
		var secs := CombatStage.fx_seconds(float(fx.get("rimSeconds", 0.0)))
		if secs <= 0.0 or CombatStage.reduced_motion() or _sprite_rect.texture == null:
			return
		var rim := _new_overlay_rect(5)
		rim.texture = _sprite_rect.texture
		rim.size = _figure_holder.size
		rim.position = _sprite_rect.position
		rim.flip_h = _sprite_rect.flip_h
		var tint := CombatStage.steel(CombatStage.rgb(fx.get("rimColour", [])), enemy)
		tint.a = 0.0
		rim.modulate = tint
		_figure_holder.add_child(rim)
		var peak: float = float(fx.get("rimAlpha", 0.6))
		var tween := rim.create_tween()
		tween.tween_method(func(t: float) -> void: rim.modulate.a = sin(t * PI) * peak, 0.0, 1.0, secs)
		tween.tween_callback(rim.queue_free)

	# A heal at a KO'd ally: the motes rise, then fall and scatter grey.
	func play_heal_fizzle() -> void:
		if not is_inside_tree():
			return
		_spawn_heal_motes(true)

	func _spawn_heal_motes(fizzle: bool, enemy: bool = false) -> void:
		var fx := CombatStage.heal_fx()
		var count: int = int(fx.get("moteCount", 0))
		var speck: float = float(fx.get("moteSizePx", 3.0))
		var rise_secs := CombatStage.fx_seconds(float(fx.get("moteRiseSeconds", 0.0)))
		if count <= 0 or rise_secs <= 0.0:
			return
		var colours: Array = fx.get("moteColours", [[1.0, 1.0, 1.0]])
		var scatter := fizzle and not CombatStage.reduced_motion()
		var rise_px: float = float(fx.get("moteRisePx", 0.0))
		var rise_fraction: float = float(fx.get("fizzleRiseFraction", 0.5)) if fizzle else 1.0
		for i in range(count):
			var mote := ColorRect.new()
			mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mote.color = CombatStage.steel(CombatStage.rgb(colours[i % colours.size()]), enemy)
			mote.size = Vector2.ONE * speck
			mote.z_index = 6
			var offset: float = (float(i) - float(count - 1) / 2.0) * float(fx.get("moteSpreadPx", 0.0))
			mote.position = Vector2(size.x / 2.0 + offset - speck / 2.0, size.y - speck)
			add_child(mote)
			var tween := mote.create_tween()
			var stagger: float = rise_secs * 0.4 * float(i) / float(count)
			if not fizzle:
				tween.set_parallel(true)
				tween.tween_property(mote, "position:y", mote.position.y - rise_px, rise_secs).set_delay(stagger)
				tween.tween_property(mote, "modulate:a", 0.0, rise_secs).set_delay(stagger).set_ease(Tween.EASE_IN)
				tween.finished.connect(mote.queue_free)
				continue
			tween.tween_interval(stagger)
			tween.tween_property(mote, "position:y", mote.position.y - rise_px * rise_fraction, rise_secs * rise_fraction)
			if scatter:
				var fall := CombatStage.fx_seconds(float(fx.get("fizzleSeconds", 0.0)))
				var drift: float = float(fx.get("fizzleScatterPx", 0.0)) * (1.0 if i % 2 == 0 else -1.0) * (0.5 + float(i % 3) * 0.5)
				tween.tween_callback(func(): mote.color = CombatStage.rgb(fx.get("greyColour", [])))
				tween.set_parallel(true)
				tween.tween_property(mote, "position:y", mote.position.y - rise_px * rise_fraction + float(fx.get("fizzleFallPx", 0.0)), fall)
				tween.tween_property(mote, "position:x", mote.position.x + drift, fall)
				tween.tween_property(mote, "modulate:a", 0.0, fall)
			else:
				tween.tween_property(mote, "modulate:a", 0.0, 0.1)
			tween.finished.connect(mote.queue_free)

	# Be a Lady launch: a brass band sweeps up the sprite.
	func play_lady_sweep() -> void:
		var secs := CombatStage.fx_seconds(float(CombatStage.lady_fx().get("sweepSeconds", 0.0)))
		if secs <= 0.0 or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var fx := CombatStage.lady_fx()
		var band := ColorRect.new()
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		band.color = CombatStage.rgb(fx.get("sweepColour", []))
		band.z_index = 6
		band.size = Vector2(size.x * 0.6, float(fx.get("sweepHeightPx", 3.0)))
		band.position = Vector2(size.x * 0.2, size.y)
		add_child(band)
		var tween := band.create_tween().set_parallel(true)
		tween.tween_property(band, "position:y", 0.0, secs)
		tween.tween_property(band, "modulate:a", 0.0, secs).set_ease(Tween.EASE_IN)
		tween.finished.connect(band.queue_free)

	# A one-frame clover-green cross at a Lady Strike's impact; bigger on a crit.
	func play_lady_glint(crit: bool) -> void:
		var fx := CombatStage.lady_fx()
		var secs := CombatStage.fx_seconds(float(fx.get("glintSeconds", 0.0)))
		if secs <= 0.0 or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var span: float = float(fx.get("glintSizePx", 10.0)) * (float(fx.get("critScale", 1.0)) if crit else 1.0)
		var thick: float = float(fx.get("glintThicknessPx", 2.0))
		var centre := size / 2.0
		for bar in [Vector2(span, thick), Vector2(thick, span)]:
			var rect := ColorRect.new()
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rect.color = CombatStage.rgb(fx.get("glintColour", []))
			rect.z_index = 6
			rect.size = bar
			rect.position = centre - bar / 2.0
			add_child(rect)
			get_tree().create_timer(secs).timeout.connect(rect.queue_free)

	# Prophet's Breath land: a cyan outline sweeps down the slot, top to bottom.
	func play_sight_outline() -> void:
		var fx := CombatStage.sight_fx()
		var secs := CombatStage.fx_seconds(float(fx.get("outlineSeconds", 0.0)))
		if secs <= 0.0 or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var reveal := Control.new()
		reveal.mouse_filter = Control.MOUSE_FILTER_IGNORE
		reveal.clip_contents = true
		reveal.z_index = 6
		reveal.size = Vector2(size.x, 0.0)
		var outline := Panel.new()
		outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		style.border_color = CombatStage.rgb(fx.get("outlineColour", []))
		style.set_border_width_all(roundi(float(fx.get("outlineThicknessPx", 2.0))))
		outline.add_theme_stylebox_override("panel", style)
		outline.size = size
		reveal.add_child(outline)
		add_child(reveal)
		var tween := reveal.create_tween()
		tween.tween_property(reveal, "size:y", size.y, secs)
		tween.tween_property(reveal, "modulate:a", 0.0, secs * 0.5)
		tween.tween_callback(reveal.queue_free)
	# Undoes play_wormhole_vanish() or play_run_off(), and any held or running pose.
	func restore_from_vanish() -> void:
		reset_stutter()
		_end_one_shot()
		_kill_run_tween()
		_sprite_rect.scale = Vector2.ONE
		_sprite_rect.modulate.a = 1.0
		_sprite_rect.visible = not _idle_frames.is_empty()
		_apply_flip()
		_kill_pan_tween(_pan_pose_tween)
		_figure_holder.scale = Vector2.ONE

	static func _run_off_fx() -> Dictionary:
		return GameData.COMBAT_VISUALS.get("pacing", {}).get("runOffFx", {})

	# A runOffFx duration, halved under quick pacing.
	static func _run_off_seconds(key: String) -> float:
		var secs: float = float(_run_off_fx().get(key, 0.0))
		return secs * 0.5 if CombatPacing.pacing_mode() == "quick" else secs

	static func _reduced_motion() -> bool:
		return bool(GameState.state.get("meta", {}).get("reducedMotion", false))

	# { dir: -1/+1 (the nearest edge), travel: px the figure slides to clear it }.
	static func run_off_path(center_x: float, stage_width: float, figure_width: float, margin: float) -> Dictionary:
		var left: bool = center_x < stage_width / 2.0
		var to_edge: float = center_x if left else stage_width - center_x
		return { "dir": -1.0 if left else 1.0, "travel": to_edge + figure_width / 2.0 + margin }

	func _run_path() -> Dictionary:
		var layer := get_parent() as Control
		var width: float = layer.size.x if layer != null and layer.size.x > 0.0 else float(STAGE_WIDTH)
		return run_off_path(position.x + size.x / 2.0, width, _figure_holder.size.x, float(_run_off_fx().get("edgeMarginPx", 0.0)))

	func _kill_run_tween() -> void:
		if _run_tween != null and _run_tween.is_valid():
			_run_tween.kill()
		_run_tween = null
		for node in _run_fx_nodes:
			if is_instance_valid(node):
				node.queue_free()
		_run_fx_nodes = []
		layout_figure()

	# Turns away, crouches a frame, then slides off the nearest edge.
	func play_run_off() -> void:
		if not is_inside_tree():
			return
		var path := _run_path()
		var dir: float = path["dir"]
		var fx := _run_off_fx()
		_kill_run_tween()
		_sprite_rect.flip_h = dir < 0.0
		var home: Vector2 = _figure_holder.position
		var crouch: float = _run_off_seconds("crouchSeconds")
		var run: float = _run_off_seconds("runSeconds")
		_run_tween = create_tween()
		var delay: float = one_shot_remaining()
		if delay > 0.0:
			_run_tween.tween_interval(delay)
		_run_tween.tween_property(_figure_holder, "position:y", home.y + float(fx.get("crouchPx", 0.0)), crouch)
		_run_tween.tween_callback(_start_run_trail.bind(home, crouch + run))
		_run_tween.tween_property(_figure_holder, "position:y", home.y, 0.0)
		_run_tween.tween_property(_figure_holder, "position:x", home.x + dir * float(path["travel"]), run).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_run_tween.tween_callback(func(): _sprite_rect.visible = false)

	# The run reversed: slides back in from the edge it left by, then faces forward.
	func play_run_in() -> void:
		if not is_inside_tree():
			return
		var path := _run_path()
		var dir: float = path["dir"]
		_kill_run_tween()
		var home: Vector2 = _figure_holder.position
		var run: float = _run_off_seconds("runSeconds")
		_sprite_rect.visible = not _idle_frames.is_empty()
		_sprite_rect.modulate.a = 1.0
		_sprite_rect.flip_h = dir > 0.0
		_figure_holder.position.x = home.x + dir * float(path["travel"])
		_run_tween = create_tween()
		_run_tween.tween_property(_figure_holder, "position:x", home.x, run).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_run_tween.tween_callback(_apply_flip)

	# Afterimages along the run and a dust kick where the fighter started.
	func _start_run_trail(home: Vector2, span: float) -> void:
		if _reduced_motion():
			return
		var fx := _run_off_fx()
		var count: int = int(fx.get("afterimageCount", 0))
		var fade: float = _run_off_seconds("afterimageFadeSeconds")
		for i in range(count):
			var ghost := _new_overlay_rect(-1)
			ghost.texture = _sprite_rect.texture
			ghost.flip_h = _sprite_rect.flip_h
			ghost.size = _figure_holder.size
			ghost.position = Vector2(_figure_holder.position.x, home.y)
			ghost.modulate = Color(1.0, 1.0, 1.0, float(fx.get("afterimageAlpha", 0.4)))
			add_child(ghost)
			_run_fx_nodes.append(ghost)
			var tween := ghost.create_tween()
			tween.tween_interval(span * float(i) / float(maxi(count, 1)) * 0.5)
			tween.tween_property(ghost, "modulate:a", 0.0, fade)
			tween.tween_callback(ghost.queue_free)
		var puff_size: float = float(fx.get("dustSizePx", 0.0))
		var dust_fade: float = _run_off_seconds("dustFadeSeconds")
		var puff := ColorRect.new()
		puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
		puff.color = Color(0.82, 0.8, 0.74, 0.6)
		puff.size = Vector2.ONE * puff_size
		puff.position = Vector2(size.x / 2.0 - puff_size / 2.0, size.y - puff_size)
		add_child(puff)
		_run_fx_nodes.append(puff)
		var dust := puff.create_tween().set_parallel(true)
		dust.tween_property(puff, "position:y", puff.position.y - float(fx.get("dustRisePx", 0.0)), dust_fade)
		dust.tween_property(puff, "modulate:a", 0.0, dust_fade)
		dust.finished.connect(puff.queue_free)
	func play_wormhole_vanish() -> void:
		if not is_inside_tree():
			return
		var tween := create_tween()
		# Let a running throw finish before folding away.
		var delay: float = one_shot_remaining()
		if delay > 0.0:
			tween.tween_interval(delay)
		tween.tween_callback(func(): _sprite_rect.pivot_offset = _sprite_rect.size / 2.0)
		tween.tween_property(_sprite_rect, "scale:x", 0.05, 0.25)
		tween.parallel().tween_property(_sprite_rect, "modulate:a", 0.0, 0.25)
		tween.tween_callback(func(): _sprite_rect.visible = false)
		tween.tween_callback(play_lens_tear)
	# One cyan and one orange band across the vanish point for a single frame;
	# none under reduced motion.
	func play_lens_tear() -> void:
		var fx: Dictionary = GameData.COMBAT_VISUALS.get("pacing", {}).get("wormholeFx", {})
		var secs := CombatStage.fx_seconds(float(fx.get("tearSeconds", 0.0)))
		if secs <= 0.0 or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var width := float(fx.get("tearWidthPx", 0.0))
		var band_h := float(fx.get("tearHeightPx", 0.0))
		var gap := float(fx.get("tearGapPx", 0.0))
		var centre := size / 2.0
		for band in [[Color(0.3, 0.95, 1.0), -gap], [Color(1.0, 0.6, 0.2), gap]]:
			var rect := ColorRect.new()
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rect.color = band[0]
			rect.z_index = 6
			rect.size = Vector2(width, band_h)
			rect.position = centre - rect.size / 2.0 + Vector2(band[1], band[1])
			add_child(rect)
			get_tree().create_timer(secs).timeout.connect(rect.queue_free)
	# The sprite blown out to a flat white shape (or back); the scale-up
	# modulate is HDR so any lit pixel clips to white.
	func set_silhouette(on: bool) -> void:
		var a := _sprite_rect.modulate.a
		_sprite_rect.modulate = Color(6.0, 6.0, 6.0, a) if on else Color(1.0, 1.0, 1.0, a)
	# A brief tint on the sprite and back (a guard-kit rewind's cyan glow).
	func glow(colour: Color, seconds: float) -> void:
		if not is_inside_tree() or seconds <= 0.0:
			return
		var tween := create_tween()
		tween.tween_property(_sprite_rect, "modulate", colour, seconds * 0.4)
		tween.tween_property(_sprite_rect, "modulate", Color.WHITE, seconds * 0.6)
	# A ⚑ over the head that pops up then falls away and fades: the spent-unit mark.
	func pop_flag() -> void:
		var fx := CombatStage.save_fx()
		if not is_inside_tree():
			return
		var flag := Label.new()
		flag.text = "⚑"
		flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flag.z_index = 6
		flag.add_theme_font_size_override("font_size", int(fx.get("flagFontSize", 20)))
		flag.add_theme_color_override("font_outline_color", Color.BLACK)
		flag.add_theme_constant_override("outline_size", 4)
		add_child(flag)
		var home := Vector2(size.x / 2.0 - 8.0, 0.0)
		flag.position = home
		var rise := CombatStage.fx_seconds(float(fx.get("flagRiseSeconds", 0.0)))
		var fall := CombatStage.fx_seconds(float(fx.get("flagFallSeconds", 0.0)))
		var tween := flag.create_tween()
		tween.tween_property(flag, "position:y", home.y - float(fx.get("flagRisePx", 0.0)), rise).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(flag, "position:y", home.y + float(fx.get("flagFallPx", 0.0)), fall).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(flag, "modulate:a", 0.0, fall)
		tween.tween_callback(flag.queue_free)
	var _shield_crack_alpha: float = 0.0
	# GUARD_MARKER_* or "" (no marker, as in live combat).
	var guard_marker: String = ""

	func set_guard_marker(value: String) -> void:
		if _shield_bursting:
			_pending_guard_marker = value
			return
		if value == guard_marker:
			return
		guard_marker = value
		_overlay.queue_redraw()

	# CombatRounds.status_icons() in the row above the head; `animate` false sets it outright.
	func set_status_icons(value: Array, animate: bool) -> void:
		_icon_row.set_icons(value, animate)

	# Statuses the armed action would add, as faded pulsing chips; [] clears.
	func set_status_preview(value: Array) -> void:
		_icon_row.set_preview_icons(value)

	# Stun hold-open actions still to pass: the Open guard marker's count pip (0 hides it).
	var open_left: int = 0

	func set_open_left(value: int) -> void:
		if value == open_left:
			return
		open_left = value
		_overlay.queue_redraw()

	# Frozen actions still to pass: the pause icon's count (0 hides it).
	var frozen_left: int = 0

	func set_frozen_left(value: int) -> void:
		if value == frozen_left:
			return
		frozen_left = value
		_overlay.queue_redraw()

	func flash_shield_crack() -> void:
		_set_shield_crack_alpha(1.0)
		if not is_inside_tree():
			return
		var tween := create_tween()
		tween.tween_method(_set_shield_crack_alpha, 1.0, 0.0, 0.3)

	func _set_shield_crack_alpha(value: float) -> void:
		_shield_crack_alpha = value
		_overlay.queue_redraw()
	func play_effect_sheet(frames: Array[Texture2D], fps: float, tint: Color = Color.WHITE) -> void:
		if frames.is_empty() or fps <= 0.0 or not is_inside_tree():
			return
		var fx := _new_overlay_rect(4)
		fx.anchor_right = 1.0
		fx.anchor_bottom = 1.0
		fx.texture = frames[0]
		fx.self_modulate = tint
		add_child(fx)
		var timer := Timer.new()
		timer.one_shot = false
		timer.wait_time = 1.0 / fps
		add_child(timer)
		var index := 0
		timer.timeout.connect(func():
			index += 1
			if index >= frames.size():
				timer.stop()
				timer.queue_free()
				fx.queue_free()
				return
			fx.texture = frames[index]
		)
		timer.start()
	# The code-drawn land effect for a sheet-less effect: a ring growing out of
	# the slot's centre in the effect's colour.
	func play_stand_in(colour: Color, seconds: float) -> void:
		if not is_inside_tree() or seconds <= 0.0:
			return
		var fx := CombatStage.item_fx()
		var ring := CombatStage.RingFx.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.z_index = 4
		ring.colour = colour
		ring.line_width = float(fx.get("ringWidthPx", 3.0))
		ring.size = size
		add_child(ring)
		var grow := func(value: float) -> void:
			ring.radius = value
			ring.queue_redraw()
		var tween := ring.create_tween()
		tween.tween_method(grow, size.x * float(fx.get("ringStartFraction", 0.1)), size.x * float(fx.get("ringEndFraction", 0.6)), seconds)
		tween.parallel().tween_property(ring, "modulate:a", 0.0, seconds)
		tween.tween_callback(ring.queue_free)

	var _guard_hidden: bool = false

	# The guard marker blinks off for `seconds`: a Blast ignored it, didn't break it.
	func flicker_guard_marker(seconds: float) -> void:
		if guard_marker == "" or not is_inside_tree():
			return
		_guard_hidden = true
		_overlay.queue_redraw()
		var tween := create_tween()
		tween.tween_interval(seconds)
		tween.tween_callback(func():
			_guard_hidden = false
			_overlay.queue_redraw()
		)

	# A small generic weapon shape spins up and out of frame.
	func spin_weapon_off() -> void:
		if not is_inside_tree() or CombatStage.reduced_motion():
			return
		var cfg: Dictionary = CombatStage.item_fx().get("disarm", {})
		var shape_size: float = float(cfg.get("sizePx", 10.0))
		var secs: float = CombatStage.fx_seconds(float(cfg.get("seconds", 0.4)))
		var shape := ColorRect.new()
		shape.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shape.z_index = 4
		shape.color = CombatStage.rgb(cfg.get("colour", []))
		shape.size = Vector2(shape_size, shape_size / 3.0)
		shape.pivot_offset = shape.size / 2.0
		shape.position = size / 2.0 - shape.size / 2.0
		add_child(shape)
		var tween := shape.create_tween().set_parallel(true)
		tween.tween_property(shape, "rotation_degrees", float(cfg.get("degrees", 720.0)), secs)
		tween.tween_property(shape, "position:y", shape.position.y - float(cfg.get("risePx", 90.0)), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(shape, "modulate:a", 0.0, secs).set_delay(secs * 0.6)
		tween.chain().tween_callback(shape.queue_free)

	var _guard_scale: float = 1.0
	var _guard_dx: float = 0.0
	var _guard_shatter: int = 0
	var _outline_alpha: float = 0.0
	var _beat_tween: Tween

	static func _beat_secs(key: String) -> float:
		return CombatStage.fx_seconds(float(CombatStage.beat_fx().get(key, 0.0)))

	func _guard_points(o: Vector2, w: float, h: float) -> PackedVector2Array:
		return PackedVector2Array([o, o + Vector2(w, 0.0), o + Vector2(w, h * 0.55), o + Vector2(w * 0.5, h), o + Vector2(0.0, h * 0.55)])

	func _guard_origin() -> Vector2:
		var w: float = CombatStage.GUARD_MARKER_SIZE.x
		var x: float = CombatStage.GUARD_MARKER_INSET if side != "enemy" else size.x - w - CombatStage.GUARD_MARKER_INSET
		return Vector2(x, CombatStage.GUARD_MARKER_INSET)

	# The marker in two halves drifting apart, fainter each frame.
	func _draw_guard_shatter() -> void:
		var w: float = CombatStage.GUARD_MARKER_SIZE.x
		var h: float = CombatStage.GUARD_MARKER_SIZE.y
		var o := _guard_origin()
		var gap := 2.5 * float(_guard_shatter)
		var colour := CombatStage.GUARD_MARKER_GUARDED_COLOUR
		colour.a *= 1.0 - 0.4 * float(_guard_shatter - 1)
		var left := PackedVector2Array([o, o + Vector2(w * 0.5, 0.0), o + Vector2(w * 0.5, h), o + Vector2(0.0, h * 0.55)])
		var right := PackedVector2Array([o + Vector2(w * 0.5, 0.0), o + Vector2(w, 0.0), o + Vector2(w, h * 0.55), o + Vector2(w * 0.5, h)])
		for i in range(left.size()):
			left[i] += Vector2(-gap, gap * 0.5)
			right[i] += Vector2(gap, gap * 0.5)
		_overlay.draw_colored_polygon(left, colour)
		_overlay.draw_colored_polygon(right, colour)

	func _set_guard_scale(value: float) -> void:
		_guard_scale = value
		_overlay.queue_redraw()

	func _set_guard_dx(value: float) -> void:
		_guard_dx = value
		_overlay.queue_redraw()

	func _set_outline_alpha(value: float) -> void:
		_outline_alpha = value
		_overlay.queue_redraw()

	func _set_guard_shatter(value: int) -> void:
		_guard_shatter = value
		_overlay.queue_redraw()

	# A short burst of `colour` specks from the sprite's middle.
	func _spawn_sparks(colour: Color) -> void:
		if not is_inside_tree():
			return
		var fx := CombatStage.beat_fx()
		var secs := _beat_secs("sparkSeconds")
		var count := int(fx.get("sparkCount", 0))
		if secs <= 0.0 or count <= 0:
			return
		var speck := float(fx.get("sparkSizePx", 3.0))
		var spread := float(fx.get("sparkSpreadPx", 14.0))
		for i in range(count):
			var rect := ColorRect.new()
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rect.z_index = 6
			rect.color = colour
			rect.size = Vector2(speck, speck)
			rect.position = size * 0.5 - rect.size * 0.5
			add_child(rect)
			var dir := Vector2.from_angle(TAU * float(i) / float(count))
			var tween := rect.create_tween().set_parallel(true)
			tween.tween_property(rect, "position", rect.position + dir * spread, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(rect, "modulate:a", 0.0, secs)
			tween.chain().tween_callback(rect.queue_free)

	# Eases the guard marker's `_guard_scale` up and back (a pulse).
	func _pulse_guard() -> void:
		var secs := _beat_secs("guardPulseSeconds")
		if secs <= 0.0 or guard_marker == "" or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var peak := float(CombatStage.beat_fx().get("guardPulseScale", 1.0))
		var tween := create_tween()
		tween.tween_method(_set_guard_scale, 1.0, peak, secs * 0.5)
		tween.tween_method(_set_guard_scale, peak, 1.0, secs * 0.5)

	# A Strike blocked by a guard: a cyan tink at the contact point and the marker's pulse.
	func play_block_tink() -> void:
		_spawn_sparks(CombatStage.rgb(CombatStage.beat_fx().get("blockColour", [])))
		_pulse_guard()

	# A Stun glancing off a guard: grey sparks.
	func play_glance_spark() -> void:
		_spawn_sparks(CombatStage.rgb(CombatStage.beat_fx().get("glanceColour", [])))

	# The guard marker slides in from beside its corner (an auto-guard).
	func play_guard_slide() -> void:
		var secs := _beat_secs("guardSlideSeconds")
		if secs <= 0.0 or guard_marker == "" or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var from := float(CombatStage.beat_fx().get("guardSlideFromPx", 0.0)) * (1.0 if side == "enemy" else -1.0)
		var tween := create_tween()
		tween.tween_method(_set_guard_dx, from, 0.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# The guard marker splits across two frames and is gone (a Stun through a guard).
	func play_guard_shatter() -> void:
		var frame := _beat_secs("guardShatterFrameSeconds")
		if frame <= 0.0 or not is_inside_tree():
			return
		_set_guard_shatter(1)
		var tween := create_tween()
		tween.tween_interval(frame)
		tween.tween_callback(_set_guard_shatter.bind(2))
		tween.tween_interval(frame)
		tween.tween_callback(_set_guard_shatter.bind(0))

	# A one-frame white outline flash (a retaliation's free swing).
	func play_outline_flash() -> void:
		var secs := _beat_secs("outlineSeconds")
		if secs <= 0.0 or not is_inside_tree():
			return
		_set_outline_alpha(float(CombatStage.beat_fx().get("outlineAlpha", 1.0)))
		var tween := create_tween()
		tween.tween_interval(secs)
		tween.tween_callback(_set_outline_alpha.bind(0.0))

	# The figure shifts by `offset` / `degrees` and settles back over `secs`.
	func _nudge_figure(offset: Vector2, degrees: float, secs: float) -> void:
		if secs <= 0.0 or CombatStage.reduced_motion() or not is_inside_tree():
			return
		if _beat_tween != null and _beat_tween.is_valid():
			_beat_tween.kill()
		var home := _figure_holder.position
		_figure_holder.pivot_offset = Vector2(_figure_holder.size.x / 2.0, _figure_holder.size.y)
		_beat_tween = create_tween()
		_beat_tween.tween_property(_figure_holder, "position", home + offset, secs * 0.4)
		_beat_tween.parallel().tween_property(_figure_holder, "rotation_degrees", degrees, secs * 0.4)
		_beat_tween.tween_property(_figure_holder, "position", home, secs * 0.6)
		_beat_tween.parallel().tween_property(_figure_holder, "rotation_degrees", 0.0, secs * 0.6)

	# A fizzled Stun's backward recoil on the attacker.
	func play_glance_recoil() -> void:
		var px := float(CombatStage.beat_fx().get("glanceRecoilPx", 0.0))
		_nudge_figure(Vector2(-px * _forward_dir(), 0.0), 0.0, _beat_secs("glanceRecoilSeconds"))

	# An evade: a sidestep and back, an afterimage staying at the original spot.
	func play_sidestep() -> void:
		if _sprite_rect.texture != null and is_inside_tree():
			var ghost := _new_overlay_rect(-1)
			ghost.texture = _sprite_rect.texture
			ghost.size = _figure_holder.size
			ghost.position = _figure_holder.position + _sprite_rect.position
			ghost.flip_h = _sprite_rect.flip_h
			ghost.modulate = Color(1.0, 1.0, 1.0, float(CombatStage.beat_fx().get("sidestepAfterimageAlpha", 0.45)))
			add_child(ghost)
			var tween := ghost.create_tween()
			tween.tween_interval(_beat_secs("sidestepSeconds") * 0.4)
			tween.tween_property(ghost, "modulate:a", 0.0, _beat_secs("sidestepSeconds") * 0.6)
			tween.tween_callback(ghost.queue_free)
		_nudge_figure(Vector2(0.0, -float(CombatStage.beat_fx().get("sidestepPx", 0.0))), 0.0, _beat_secs("sidestepSeconds"))

	# A failed Leg it: a stumble forward and a tilt, then recover.
	func play_stumble() -> void:
		var fx := CombatStage.beat_fx()
		var fwd := _forward_dir()
		_nudge_figure(Vector2(float(fx.get("stumbleForwardPx", 0.0)) * fwd, 0.0), float(fx.get("stumbleDegrees", 0.0)) * fwd, _beat_secs("stumbleSeconds"))

	# A brass pip rising off the sprite, with a sparkle.
	func play_level_pip() -> void:
		var fx := CombatStage.beat_fx()
		var secs := _beat_secs("levelPipSeconds")
		if secs <= 0.0 or not is_inside_tree():
			return
		var colour := CombatStage.rgb(fx.get("levelPipColour", []))
		var pip := Label.new()
		pip.text = str(fx.get("levelPipText", ""))
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.z_index = 6
		pip.add_theme_font_size_override("font_size", int(fx.get("levelPipFontSize", 14)))
		pip.add_theme_color_override("font_color", colour)
		pip.add_theme_color_override("font_outline_color", Color.BLACK)
		pip.add_theme_constant_override("outline_size", 3)
		add_child(pip)
		pip.position = Vector2(size.x / 2.0 - 10.0, size.y * 0.3)
		var tween := pip.create_tween().set_parallel(true)
		tween.tween_property(pip, "position:y", pip.position.y - float(fx.get("levelPipRisePx", 0.0)), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(pip, "modulate:a", 0.0, secs * 0.4).set_delay(secs * 0.6)
		tween.chain().tween_callback(pip.queue_free)
		_spawn_sparks(colour)

	# A reinforcement slides in from beyond its band's edge (`out` plays it
	# backwards, for a Rewind); none under reduced motion.
	func play_slide_in(out: bool = false) -> void:
		var secs := _beat_secs("slideInSeconds")
		if secs <= 0.0 or CombatStage.reduced_motion() or not is_inside_tree():
			return
		var dir := 1.0 if side == "enemy" else -1.0
		var edge := (CombatStage.STAGE_WIDTH - position.x) if side == "enemy" else (position.x + size.x)
		var home := _figure_holder.position
		var away := home + Vector2(dir * edge, 0.0)
		if _beat_tween != null and _beat_tween.is_valid():
			_beat_tween.kill()
		_figure_holder.position = home if out else away
		_beat_tween = create_tween()
		_beat_tween.tween_property(_figure_holder, "position", away if out else home, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Orange streaks at the feet, trailing a boosted Leg it as it runs off.
	func play_leg_it_streak() -> void:
		if not is_inside_tree() or CombatStage.reduced_motion():
			return
		var cfg: Dictionary = CombatStage.item_fx().get("legItStreak", {})
		var path := _run_path()
		var dir: float = path["dir"]
		var length: float = float(cfg.get("lengthPx", 18.0))
		var secs: float = _run_off_seconds("crouchSeconds") + _run_off_seconds("runSeconds")
		var fade: float = CombatStage.fx_seconds(float(cfg.get("seconds", 0.3)))
		var count: int = int(cfg.get("count", 3))
		for i in range(count):
			var streak := ColorRect.new()
			streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
			streak.z_index = -1
			streak.color = CombatStage.rgb(cfg.get("colour", []))
			streak.size = Vector2(length, 2.0)
			streak.position = Vector2(size.x / 2.0 - (length if dir > 0.0 else 0.0), size.y - 4.0 - 4.0 * float(i))
			add_child(streak)
			_run_fx_nodes.append(streak)
			var tween := streak.create_tween().set_parallel(true)
			tween.tween_property(streak, "position:x", streak.position.x + dir * float(path["travel"]), secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_property(streak, "modulate:a", 0.0, fade).set_delay(maxf(secs - fade, 0.0))
			tween.chain().tween_callback(streak.queue_free)

	var _shield_loop_rect: TextureRect
	var _shield_loop_timer: Timer
	var _shield_loop_frames: Array[Texture2D] = []
	var _shield_loop_index: int = 0

	func set_shield_loop(frames: Array[Texture2D], fps: float, active: bool) -> void:
		if _shield_loop_rect == null:
			_shield_loop_rect = _new_overlay_rect(3)
			_shield_loop_rect.anchor_right = 1.0
			_shield_loop_rect.anchor_bottom = 1.0
			_shield_loop_rect.visible = false
			add_child(_shield_loop_rect)
			_shield_loop_timer = Timer.new()
			_shield_loop_timer.one_shot = false
			_shield_loop_timer.timeout.connect(_advance_shield_loop)
			add_child(_shield_loop_timer)

		_shield_loop_frames = frames
		_shield_loop_rect.self_modulate = CombatStage.steel(Color.WHITE, side == "enemy")
		var should_show: bool = active and not frames.is_empty() and fps > 0.0
		_shield_loop_rect.visible = should_show
		if should_show:
			_shield_loop_rect.texture = frames[_shield_loop_index % frames.size()]
			_shield_loop_timer.wait_time = 1.0 / fps
			_shield_loop_timer.start()
		else:
			_shield_loop_timer.stop()
			_shield_loop_index = 0

	func _advance_shield_loop() -> void:
		if _shield_loop_frames.is_empty():
			return
		_shield_loop_index = (_shield_loop_index + 1) % _shield_loop_frames.size()
		_shield_loop_rect.texture = _shield_loop_frames[_shield_loop_index]

	# Shield hex panels (the stand-in while the shield sheet is empty): `_shield_alpha` /
	# `_shield_shift` per panel, bottom row first; `_shield_fraction` is the drawn level.
	var _shield_fraction: float = 0.0
	var _shield_alpha := PackedFloat32Array()
	var _shield_shift := PackedVector2Array()
	var _shield_phase: float = 0.0
	var _shield_tween: Tween
	var _shimmer_tween: Tween
	var _shield_bursting: bool = false
	var _pending_guard_marker: String = ""

	static func shield_panels() -> Dictionary:
		return CombatStage.effect_data("shield").get("panels", {})

	static func shield_panel_count() -> int:
		var cfg := shield_panels()
		return int(cfg.get("cols", 0)) * int(cfg.get("rows", 0))

	# Panels showing at pool fraction `fraction`: any pool left shows at least one.
	static func shield_visible_count(fraction: float) -> int:
		return clampi(ceili(fraction * float(shield_panel_count()) - 0.0001), 0, shield_panel_count())

	# Sets the Shield to pool `fraction` (0 = down). `animate` assembles new
	# panels bottom-up, sheds the lost ones downward, or bursts the rest on a
	# break; otherwise (or under reduced motion) it sets the density outright.
	# The shimmer runs whenever panels show.
	func set_shield_level(fraction: float, animate: bool) -> void:
		var n := shield_panel_count()
		if n <= 0:
			return
		var before := shield_visible_count(_shield_fraction) if _shield_alpha.size() == n else 0
		var after := shield_visible_count(fraction)
		if _shield_loop_rect != null:
			var cfg := shield_panels()
			_shield_loop_rect.modulate.a = lerpf(float(cfg.get("sparseAlpha", 0.2)), float(cfg.get("fullAlpha", 0.65)), fraction) / maxf(float(cfg.get("fullAlpha", 0.65)), 0.01)
		if not animate or CombatStage.reduced_motion() or not is_inside_tree() or before == after:
			_snap_shield(after, fraction)
		elif after > before:
			_assemble_shield(before, after, fraction)
		elif after > 0:
			_shed_shield(before, after, fraction)
		else:
			_burst_shield(before)
		_sync_shimmer()

	func _snap_shield(count: int, fraction: float) -> void:
		var n := shield_panel_count()
		if _shield_tween != null:
			_shield_tween.kill()
		_end_shield_burst()
		_shield_alpha.resize(n)
		_shield_shift.resize(n)
		for i in range(n):
			_shield_alpha[i] = 1.0 if i < count else 0.0
			_shield_shift[i] = Vector2.ZERO
		_shield_fraction = fraction
		_overlay.queue_redraw()

	func _assemble_shield(before: int, after: int, fraction: float) -> void:
		_snap_shield(before, fraction)
		var secs := CombatStage.fx_seconds(float(shield_panels().get("assembleSeconds", 0.0)))
		_shield_tween = create_tween().set_parallel(true)
		for i in range(before, after):
			var delay := secs * 0.6 * float(i - before) / float(after - before)
			_shield_tween.tween_method(_set_panel_alpha.bind(i), 0.0, 1.0, secs * 0.4).set_delay(delay)

	func _shed_shield(before: int, after: int, fraction: float) -> void:
		_snap_shield(before, fraction)
		var cfg := shield_panels()
		var secs := CombatStage.fx_seconds(float(cfg.get("shedSeconds", 0.0)))
		var fall := float(cfg.get("fallPx", 0.0))
		_shield_tween = create_tween().set_parallel(true)
		for i in range(after, before):
			_shield_tween.tween_method(_set_panel_alpha.bind(i), 1.0, 0.0, secs)
			_shield_tween.tween_method(_set_panel_shift.bind(i), Vector2.ZERO, Vector2(0.0, fall), secs)

	func _burst_shield(before: int) -> void:
		var fraction := _shield_fraction
		_snap_shield(before, fraction)
		var cfg := shield_panels()
		var cols := int(cfg.get("cols", 1))
		var rows := int(cfg.get("rows", 1))
		var secs := CombatStage.fx_seconds(float(cfg.get("burstSeconds", 0.0)))
		var reach := float(cfg.get("burstPx", 0.0))
		_shield_bursting = true
		_pending_guard_marker = guard_marker
		_shield_tween = create_tween().set_parallel(true)
		for i in range(before):
			var out := Vector2((float(i % cols) + 0.5) / float(cols) - 0.5, 0.5 - (floorf(float(i) / float(cols)) + 0.5) / float(rows)).normalized() * reach
			_shield_tween.tween_method(_set_panel_alpha.bind(i), 1.0, 0.0, secs)
			_shield_tween.tween_method(_set_panel_shift.bind(i), Vector2.ZERO, out, secs)
		_shield_tween.chain().tween_callback(_finish_shield_burst)

	func _finish_shield_burst() -> void:
		_snap_shield(0, 0.0)
		_sync_shimmer()

	# Ends a burst in progress, the guard marker settling on the real state.
	func _end_shield_burst() -> void:
		if not _shield_bursting:
			return
		_shield_bursting = false
		if _pending_guard_marker != guard_marker:
			guard_marker = _pending_guard_marker
			_overlay.queue_redraw()

	func _set_panel_alpha(value: float, index: int) -> void:
		_shield_alpha[index] = value
		_overlay.queue_redraw()

	func _set_panel_shift(value: Vector2, index: int) -> void:
		_shield_shift[index] = value
		_overlay.queue_redraw()

	func _set_shield_phase(value: float) -> void:
		_shield_phase = value
		_overlay.queue_redraw()

	func _sync_shimmer() -> void:
		var showing := _shield_fraction > 0.0 and is_inside_tree()
		if showing and _shimmer_tween == null:
			var secs := float(shield_panels().get("shimmerSeconds", 0.0))
			if secs > 0.0:
				_shimmer_tween = create_tween().set_loops()
				_shimmer_tween.tween_method(_set_shield_phase, 0.0, 1.0, secs)
		elif not showing and _shimmer_tween != null:
			_shimmer_tween.kill()
			_shimmer_tween = null

	func _draw_shield_panels() -> void:
		var cfg := shield_panels()
		var cols := int(cfg.get("cols", 0))
		var rows := int(cfg.get("rows", 0))
		if cols <= 0 or rows <= 0 or _shield_alpha.size() != cols * rows or not _shield_loop_frames.is_empty():
			return
		var base := lerpf(float(cfg.get("sparseAlpha", 0.2)), float(cfg.get("fullAlpha", 0.65)), _shield_fraction)
		var cell := Vector2(size.x / float(cols), size.y / float(rows))
		var radius := minf(cell.x, cell.y) * 0.55
		var colour := CombatStage.steel(CombatStage.rgb(CombatStage.effect_data("shield").get("colour", [])), side == "enemy")
		for i in range(cols * rows):
			var a := _shield_alpha[i]
			if a <= 0.001:
				continue
			var shimmer := lerpf(0.65, 1.0, 0.5 + 0.5 * sin(TAU * (_shield_phase + float(i) * 0.17)))
			if _shield_fraction < 0.34 and sin(TAU * (_shield_phase * 3.0 + float(i) * 0.37)) < -0.3:
				shimmer *= 0.25
			var centre := Vector2((float(i % cols) + 0.5) * cell.x, size.y - (floorf(float(i) / float(cols)) + 0.5) * cell.y) + _shield_shift[i]
			var points := PackedVector2Array()
			for k in range(7):
				points.append(centre + Vector2.from_angle(TAU * float(k) / 6.0) * radius)
			var alpha := a * base * shimmer
			_overlay.draw_colored_polygon(points.slice(0, 6), Color(colour, alpha * 0.45))
			_overlay.draw_polyline(points, Color(colour, minf(alpha * 1.4, 1.0)), 1.0)

	func _start_one_shot(steps: Array[PoseStep], fps: float, hold_last_frame: bool) -> void:
		if steps.is_empty():
			return
		_one_shot_steps = steps
		_one_shot_index = 0
		_one_shot_hold_last_frame = hold_last_frame
		_apply_pose_step(steps[0])
		_sprite_rect.visible = true
		if steps.size() < 2 or fps <= 0.0:
			_end_one_shot()
			return
		_one_shot_timer.wait_time = 1.0 / fps
		_one_shot_timer.start()
	func _apply_pose_step(step: PoseStep) -> void:
		_sprite_rect.texture = step.texture
		_sprite_rect.position = step.offset
		_sprite_rect.pivot_offset = _sprite_rect.size / 2.0
		_sprite_rect.rotation_degrees = step.rotation_degrees
		_sprite_rect.modulate.a = step.alpha
	func _advance_one_shot() -> void:
		if _one_shot_steps.is_empty():
			return
		_one_shot_index += 1
		if _one_shot_index >= _one_shot_steps.size():
			if _one_shot_hold_last_frame:
				_one_shot_timer.stop()
				return
			_end_one_shot()
			return
		_apply_pose_step(_one_shot_steps[_one_shot_index])
	func _end_one_shot() -> void:
		_one_shot_timer.stop()
		_one_shot_steps = []
		_one_shot_index = 0
		_sprite_rect.position = Vector2.ZERO
		_sprite_rect.rotation_degrees = 0.0
		_sprite_rect.modulate.a = 1.0
		if not _idle_frames.is_empty():
			_sprite_rect.texture = _idle_frames[_idle_frame_index]
		else:
			_sprite_rect.visible = false
			_sprite_rect.texture = null

	func _draw() -> void:
		if _idle_frames.is_empty():
			var rect := Rect2(Vector2.ZERO, size)
			draw_rect(rect, fill_color, true)
			draw_rect(rect, Color(0, 0, 0, 0.55), false, 2.0)

	func _draw_overlay() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		if is_focused:
			_draw_selection_arrow()
		if flash_alpha > 0.0:
			_overlay.draw_rect(rect, Color(1.0, 1.0, 1.0, flash_alpha), true)
		if _anger_flash_alpha > 0.0:
			var red := CombatStage.rgb(CombatStage.anger_fx().get("landColour", []))
			_overlay.draw_rect(rect, Color(red, _anger_flash_alpha), true)
		if _shield_crack_alpha > 0.0:
			_overlay.draw_rect(rect, Color(0.4, 0.85, 1.0, _shield_crack_alpha * 0.55), true)
			_overlay.draw_rect(rect.grow(-2.0), Color(0.85, 0.95, 1.0, _shield_crack_alpha), false, 2.0)
		_draw_shield_panels()
		if _guard_shatter > 0:
			_draw_guard_shatter()
		elif guard_marker != "" and not _guard_hidden:
			_draw_guard_marker()
		if _outline_alpha > 0.0:
			_overlay.draw_rect(Rect2(Vector2.ZERO, size).grow(-1.0), Color(1.0, 1.0, 1.0, _outline_alpha), false, 2.0)
		if frozen_left > 0:
			_draw_pause_icon()

	# Two pixel bars and the frozen count, centred above the head (clear of
	# the corner guard marker and badges).
	func _draw_pause_icon() -> void:
		var font: Font = ThemeDB.fallback_font
		var text := str(frozen_left)
		var fs: int = CombatStage.PAUSE_ICON_FONT_SIZE
		var bar: Vector2 = CombatStage.PAUSE_ICON_BAR
		var gap: float = CombatStage.PAUSE_ICON_GAP
		var text_w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var total: float = bar.x * 2.0 + gap + 3.0 + text_w
		var x: float = roundf((size.x - total) / 2.0)
		var y: float = CombatStage.PAUSE_ICON_TOP
		for i in range(2):
			var r := Rect2(x + i * (bar.x + gap), y, bar.x, bar.y)
			_overlay.draw_rect(r.grow(1.0), Color(0, 0, 0, 0.8), true)
			_overlay.draw_rect(r, CombatStage.PAUSE_ICON_COLOUR, true)
		var tx: float = x + bar.x * 2.0 + gap + 3.0
		var ty: float = y + bar.y
		_overlay.draw_string_outline(font, Vector2(tx, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.8))
		_overlay.draw_string(font, Vector2(tx, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CombatStage.PAUSE_ICON_COLOUR)

	# A small shield at the slot's back top corner: filled while Guarded,
	# hollow while Open.
	func _draw_guard_marker() -> void:
		var w: float = CombatStage.GUARD_MARKER_SIZE.x
		var h: float = CombatStage.GUARD_MARKER_SIZE.y
		var x: float = CombatStage.GUARD_MARKER_INSET if side != "enemy" else size.x - w - CombatStage.GUARD_MARKER_INSET
		var o := Vector2(x + _guard_dx, CombatStage.GUARD_MARKER_INSET)
		var points := _guard_points(o, w, h)
		if _guard_scale != 1.0:
			var centre := o + Vector2(w, h) * 0.5
			for i in range(points.size()):
				points[i] = centre + (points[i] - centre) * _guard_scale
		var outline := points.duplicate()
		outline.append(o)
		match guard_marker:
			CombatStage.GUARD_MARKER_GUARDED:
				_overlay.draw_colored_polygon(points, CombatStage.GUARD_MARKER_GUARDED_COLOUR)
				_overlay.draw_polyline(outline, Color(0, 0, 0, 0.6), 1.0)
			_:
				_overlay.draw_polyline(outline, CombatStage.GUARD_MARKER_OPEN_COLOUR, 2.0)
				if open_left > 0:
					StatusIconRow.draw_digit(_overlay, mini(open_left, 9), o + Vector2(w * 0.5 - 1.5, h * 0.3), CombatStage.GUARD_MARKER_OPEN_COLOUR)

	# §2.2: a subtle arrow marks the selected sprite.
	func _draw_selection_arrow() -> void:
		var cx: float = size.x / 2.0
		var tip_y: float = -2.0
		var points := PackedVector2Array([
			Vector2(cx - 7.0, tip_y - 10.0),
			Vector2(cx + 7.0, tip_y - 10.0),
			Vector2(cx, tip_y),
		])
		_overlay.draw_colored_polygon(points, Color(1.0, 0.86, 0.35, 0.95))

var _enemy_slots: Dictionary = {}  # enemy index (int) -> StageSlot
var _player_slots: Dictionary = {}  # -1 (player) or ally index (int) -> StageSlot
var _slot_layer: Control
var _vignette: TextureRect
var _top_clearance: float = 0.0
# Display keys per side in front-to-back order, as of the last sync().
var _player_order: Array = []
var _enemy_order: Array = []
# Waiting fighters per side: fighter id -> small distant StageSlot, plus the
# "+N" overflow label.
var _reserve_slots: Dictionary = { "player": {}, "enemy": {} }
var _reserve_order: Dictionary = { "player": [], "enemy": [] }
var _reserve_overflow: Dictionary = { "player": 0, "enemy": 0 }
var _reserve_labels: Dictionary = {}  # side -> Label
# Slots just created for a fighter that was waiting: slot -> Rect2 it enters from.
var _entering: Dictionary = {}
var _figure_box_by_frame: Dictionary = {}  # first idle frame's instance id -> Rect2 (px)
var _backdrop_texture: TextureRect
var _backdrop_fill: ColorRect
var _pinch_rect: ColorRect
var _singularity := Vector2.INF
var _default_attack_keyposes: Array[Texture2D] = []
var _default_attack_fps: float = 12.0
var _default_hit_keyposes: Array[Texture2D] = []
var _default_hit_fps: float = 10.0
var _default_ko_keyposes: Array[Texture2D] = []
var _default_ko_fps: float = 12.0
# GameData.combat_templates() at build time: manifest entries plus the
# discovered territorial variants.
var _templates: Dictionary = {}
var _idle_frames_by_template: Dictionary = {}
var _empty_idle_frames: Array[Texture2D] = []
var _attack_keyposes_by_template: Dictionary = {}
var _hit_keyposes_by_template: Dictionary = {}
var _ko_keyposes_by_template: Dictionary = {}
var _cast_keyposes_by_template: Dictionary = {}
var _throw_keyposes_by_template: Dictionary = {}
var _effect_frames_by_key: Dictionary = {}
var _stage_shake_layer: Control
var _rewind_fx: ColorRect
var _intro_active := false
var _intro_tween: Tween = null
var _intro_extra_tweens: Array[Tween] = []
var _intro_finals: Array = []  # { slot, x } per fighter, its resting x
var _intro_fades: Array = []  # { node, alpha } the reserves fading in
var _intro_dust: Array = []


# The stage fills whatever region the screen gives it; slots re-stage to fit.
func set_stage_size(value: Vector2) -> void:
	size = value
	if _stage_shake_layer != null:
		_fit_layers_to_size()
		_layout_all_slots()


# Stage-space y above which the screen overlays chrome (the turn-order strip)
# that sprites must stand clear of.
func set_top_clearance(value: float) -> void:
	_top_clearance = value
	_place_rewind_label()
	if _slot_layer != null:
		_layout_all_slots()


# The rewind label sits just below the strip's reserved band so no card, expanded or not, covers it.
func _place_rewind_label() -> void:
	if _rewind_fx == null or _rewind_fx.get_child_count() == 0:
		return
	var margin := float(GameData.COMBAT_VISUALS.get("pacing", {}).get("rewindEffect", {}).get("labelMargin", 10))
	(_rewind_fx.get_child(0) as Label).position = Vector2(margin, _top_clearance + margin)


func _fit_layers_to_size() -> void:
	for layer in [_stage_shake_layer, _backdrop_fill, _backdrop_texture, _slot_layer, _vignette, _rewind_fx]:
		if layer == null:
			continue
		layer.position = Vector2.ZERO
		layer.size = size
	if _rewind_fx != null:
		(_rewind_fx.material as ShaderMaterial).set_shader_parameter("stage_px", size)


# Shows or clears the VHS-rewind look and its corner label over the whole
# stage; tuning is data/combat_visuals.json pacing.rewindEffect.
func set_rewind_effect(active: bool) -> void:
	if _rewind_fx != null:
		_rewind_fx.visible = active


func is_rewind_effect_active() -> bool:
	return _rewind_fx != null and _rewind_fx.visible


static func _rewind_material() -> ShaderMaterial:
	var fx_data: Dictionary = GameData.COMBAT_VISUALS.get("pacing", {}).get("rewindEffect", {})
	var mat := ShaderMaterial.new()
	mat.shader = VHS_REWIND_SHADER
	for pair in [["scanlineStrength", "scanline_strength"], ["scanlinePeriodPx", "scanline_period_px"], ["wobblePx", "wobble_px"], ["tearPx", "tear_px"], ["tearSpeed", "tear_speed"], ["tearHeight", "tear_height"], ["bleedPx", "bleed_px"], ["noiseStrength", "noise_strength"]]:
		if fx_data.has(pair[0]):
			mat.set_shader_parameter(pair[1], float(fx_data[pair[0]]))
	var tint: Array = fx_data.get("tint", [])
	if tint.size() == 4:
		mat.set_shader_parameter("tint", Color(tint[0], tint[1], tint[2], tint[3]))
	return mat


# data/combat_visuals.json pacing.saveFx.
static func save_fx() -> Dictionary:
	return GameData.COMBAT_VISUALS.get("pacing", {}).get("saveFx", {})


# The VHS rewind look as a vignetted patch over `slot` for saveFx.localRewindSeconds
# (a player Failsafe's local rewind); returns that time, 0 under reduced motion.
func play_local_rewind(slot: StageSlot) -> float:
	var fx := save_fx()
	var secs := fx_seconds(float(fx.get("localRewindSeconds", 0.0)))
	if secs <= 0.0 or reduced_motion() or slot == null or _slot_layer == null or not _slot_layer.is_inside_tree():
		return 0.0
	var pad := float(fx.get("padPx", 0.0))
	var patch := ColorRect.new()
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patch.z_index = 6
	patch.position = slot.position - Vector2(pad, pad)
	patch.size = slot.size + Vector2(pad, pad) * 2.0
	var mat := _rewind_material()
	mat.set_shader_parameter("stage_px", patch.size)
	mat.set_shader_parameter("vignette_inner", float(fx.get("vignetteInner", 0.2)))
	patch.material = mat
	_slot_layer.add_child(patch)
	get_tree().create_timer(secs).timeout.connect(patch.queue_free)
	return secs


func _build_rewind_fx() -> ColorRect:
	var fx_data: Dictionary = GameData.COMBAT_VISUALS.get("pacing", {}).get("rewindEffect", {})
	var fx := ColorRect.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.visible = false
	fx.material = _rewind_material()
	var label := Label.new()
	label.text = str(fx_data.get("label", ""))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", int(fx_data.get("labelFontSize", 18)))
	var col: Array = fx_data.get("labelColour", [1.0, 1.0, 1.0, 1.0])
	label.add_theme_color_override("font_color", Color(col[0], col[1], col[2], col[3]))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	var margin := float(fx_data.get("labelMargin", 10))
	label.position = Vector2(margin, margin)
	fx.add_child(label)
	return fx


func sync(combat: Dictionary, player: Dictionary, frozen_roster: Dictionary) -> void:
	if get_child_count() == 0:
		_build()

	_sync_backdrop(combat["context"], combat.get("locationKey", ""))
	TexturePrefetch.release_all()

	var enemies: Array = frozen_roster.get("enemies", combat["enemies"])
	var allies: Array = frozen_roster.get("allies", combat["allies"])
	var enemy_queue: Array = frozen_roster.get("enemyQueue", combat.get("enemyQueue", []))
	var ally_queue: Array = frozen_roster.get("allyQueue", combat.get("allyQueue", []))
	var selection: Dictionary = combat["selection"]
	var player_koed: bool = frozen_roster.get("playerKoed", player.get("koed", false))
	var player_entries := _player_display_entries(player, allies, selection, player_koed)
	_sync_band(_player_slots, player_entries, "player")

	var enemy_entries := _enemy_display_entries(enemies, selection)
	_sync_band(_enemy_slots, enemy_entries, "enemy")
	_player_order = player_entries.map(func(e): return e["index"])
	_enemy_order = enemy_entries.map(func(e): return e["index"])
	_layout_all_slots()
	_start_entries()
	_sync_reserves("player", ally_queue.map(func(a): return _ally_fighter_id(a)), ally_queue, "contactId")
	_sync_reserves("enemy", enemy_queue.map(func(e): return _enemy_fighter_id(e, -1)), enemy_queue, "")
	var player_slot: StageSlot = _player_slots.get(-1)
	if player_slot != null:
		var shield_entry: Dictionary = _effect_frames_by_key.get("shield", {})
		player_slot.set_shield_loop(shield_entry.get("frames", _empty_idle_frames), shield_entry.get("fps", 0.0), player["shieldPool"] > 0)


# A slot's Shield loop and Time Pearl freeze, for callers that track them
# per combatant (sync() itself sets only the player's Shield loop).
func set_slot_shield(slot: StageSlot, fraction: float, animate: bool = false) -> void:
	var shield_entry: Dictionary = _effect_frames_by_key.get("shield", {})
	slot.set_shield_loop(shield_entry.get("frames", _empty_idle_frames), shield_entry.get("fps", 0.0), fraction > 0.0)
	slot.set_shield_level(fraction, animate)


func set_slot_frozen(slot: StageSlot, frozen: bool, animate: bool = false) -> void:
	slot.set_frozen_visual(frozen, animate)


var _hold_serial := 0


func _on_slot_gui_input(event: InputEvent, side: String, key: int) -> void:
	if TouchInput.is_emulated_mouse(event):
		return
	var pressed: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed)
	if not pressed:
		if event is InputEventScreenTouch or event is InputEventMouseButton:
			_hold_serial += 1
			subject_released.emit()
		return
	var target_type: String = "enemy" if side == "enemy" else ("player" if key == -1 else "ally")
	var target := { "type": target_type, "index": key }
	subject_tapped.emit(target)
	_hold_serial += 1
	var serial := _hold_serial
	await get_tree().create_timer(PEEK_HOLD_SECONDS).timeout
	if serial == _hold_serial:
		subject_held.emit(target)


func resolve_target_slot(target: Dictionary) -> StageSlot:
	if target["type"] == "player":
		return _player_slots.get(-1)
	if target["type"] == "ally":
		return _player_slots.get(target["index"])
	if target["type"] == "enemy":
		return _enemy_slots.get(target["index"])
	return null


# `strength` scales the hp-fraction magnitude (a chip's lighter shake, a
# crit's heavier one).
func shake(dmg: int, hp_max: int, strength: float = 1.0) -> void:
	if _stage_shake_layer == null or not _stage_shake_layer.is_inside_tree() or reduced_motion():
		return
	var magnitude: float = _shake_magnitude(dmg, hp_max) * strength
	var base_pos: Vector2 = _stage_shake_layer.position
	var tween := create_tween()
	tween.tween_property(_stage_shake_layer, "position", base_pos + Vector2(magnitude, 0.0), 0.03)
	tween.tween_property(_stage_shake_layer, "position", base_pos + Vector2(-magnitude, magnitude * 0.5), 0.05)
	tween.tween_property(_stage_shake_layer, "position", base_pos + Vector2(magnitude * 0.5, -magnitude * 0.4), 0.05)
	tween.tween_property(_stage_shake_layer, "position", base_pos, 0.06)


func _shake_magnitude(dmg: int, hp_max: int) -> float:
	if hp_max <= 0:
		return SHAKE_MIN_PX
	var frac: float = clampf(float(dmg) / float(hp_max), 0.0, 1.0)
	return clampf(SHAKE_MIN_PX + (SHAKE_MAX_PX - SHAKE_MIN_PX) * (frac / SHAKE_FULL_FRACTION), SHAKE_MIN_PX, SHAKE_MAX_PX)


# `size_scale` scales the number's font (a chip's smaller one, a crit's bigger).
func spawn_damage_number(slot: StageSlot, dmg: int, size_scale: float = 1.0, brass: bool = false, heal: bool = false, from_point: Vector2 = Vector2.INF) -> void:
	var layer: Node = slot.get_parent()
	if layer == null:
		return
	var label := Label.new()
	label.text = ("+%d" if heal else "-%d") % dmg
	label.add_theme_font_size_override("font_size", roundi(DAMAGE_NUMBER_FONT_SIZE * size_scale))
	var colour := Color(1.0, 0.35, 0.3)
	if heal:
		colour = rgb(heal_fx().get("numberColour", []))
	elif brass:
		colour = rgb(lady_fx().get("numberColour", []))
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 5
	layer.add_child(label)
	label.position = slot.position + slot.size * 0.5 - Vector2(12.0, 10.0)
	if not label.is_inside_tree():
		return
	var tween := label.create_tween()
	var landing_y: float = label.position.y
	if from_point != Vector2.INF:
		# Spawns at the singularity and flies out to the target first.
		var landing: Vector2 = label.position
		label.position = from_point - Vector2(12.0, 10.0)
		tween.tween_property(label, "position", landing, fx_seconds(float(removal_fx().get("blackHole", {}).get("numberFlySeconds", 0.0))))
	tween.tween_property(label, "position:y", landing_y - DAMAGE_NUMBER_RISE_PX, DAMAGE_NUMBER_DURATION)
	tween.parallel().tween_property(label, "modulate:a", 0.0, DAMAGE_NUMBER_DURATION)
	tween.tween_callback(label.queue_free)


# A bare `text` number rising off `slot` in `colour` (a blocked hit's "0").
func spawn_text_number(slot: StageSlot, text: String, colour: Color) -> void:
	var layer: Node = slot.get_parent()
	if layer == null:
		return
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", DAMAGE_NUMBER_FONT_SIZE)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 5
	layer.add_child(label)
	label.position = slot.position + slot.size * 0.5 - Vector2(6.0, 10.0)
	if not label.is_inside_tree():
		return
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - DAMAGE_NUMBER_RISE_PX, DAMAGE_NUMBER_DURATION)
	tween.parallel().tween_property(label, "modulate:a", 0.0, DAMAGE_NUMBER_DURATION)
	tween.tween_callback(label.queue_free)


# A beat with no target lands on `fallback_target` (caller-supplied, e.g.
# Time Pearl's selected enemy), or the player when that's empty too. An
# `enemy`-used item's land takes the steel-shifted palette (steel()).
func play_effect(beat: Dictionary, effect_key: String, fallback_target: Dictionary = {}, enemy: bool = false) -> void:
	var entry: Dictionary = _effect_frames_by_key.get(effect_key, {})
	var frames: Array[Texture2D] = entry.get("frames", _empty_idle_frames)
	var target: Dictionary = _beat_target(beat)
	if target["type"] == "":
		target = fallback_target if not fallback_target.is_empty() else { "type": "player", "index": -1 }
	var slot: StageSlot = resolve_target_slot(target)
	if slot == null:
		return
	if frames.is_empty():
		var data := effect_data(effect_key)
		slot.play_stand_in(steel(rgb(data.get("landColour", data.get("colour", []))), enemy), fx_seconds(float(data.get("landSeconds", 0.0))))
	else:
		slot.play_effect_sheet(frames, entry.get("fps", 0.0), steel(Color.WHITE, enemy))


# A tinted pixel spark (and a short trail) arcs from one slot to another over
# the effect's travelSeconds; returns that flight time (0 when it has none).
func play_travel(from_slot: StageSlot, to_slot: StageSlot, effect_key: String, enemy: bool = false) -> float:
	var data := effect_data(effect_key)
	var secs: float = fx_seconds(float(data.get("travelSeconds", 0.0)))
	if secs <= 0.0 or from_slot == null or to_slot == null or _slot_layer == null or not _slot_layer.is_inside_tree():
		return 0.0
	_fly_spark(_slot_centre(from_slot), _slot_centre(to_slot), secs, steel(rgb(data.get("colour", [])), enemy), float(item_fx().get("arcPx", 14.0)))
	return secs


# A multi-target unit's travel (proposal §3.17): one spark flies the first
# multiSplitFraction of the way toward the targets' centre, then splits into
# one spark per slot in `to_slots`, the k-th arriving multi_stagger() × k
# after the first so each lands on its own beat. Returns the first's flight
# time (the effect's travelSeconds; 0 when it has none).
func play_split_travel(from_slot: StageSlot, to_slots: Array, effect_key: String, enemy: bool = false) -> float:
	var data := effect_data(effect_key)
	var secs: float = fx_seconds(float(data.get("travelSeconds", 0.0)))
	if secs <= 0.0 or from_slot == null or _slot_layer == null or not _slot_layer.is_inside_tree():
		return 0.0
	var ends: Array[Vector2] = []
	for slot in to_slots:
		if slot != null and slot != from_slot:
			ends.append(_slot_centre(slot))
	if ends.is_empty():
		return secs
	var fx := item_fx()
	var colour := steel(rgb(data.get("colour", [])), enemy)
	var arc: float = float(fx.get("arcPx", 14.0))
	var split: float = clampf(float(fx.get("multiSplitFraction", 0.4)), 0.0, 1.0)
	var start := _slot_centre(from_slot)
	var centre := Vector2.ZERO
	for end in ends:
		centre += end
	var fork := start.lerp(centre / float(ends.size()), split)
	var lead: float = secs * split
	if lead > 0.0:
		_fly_spark(start, fork, lead, colour, arc * split)
	for k in range(ends.size()):
		_fly_spark(fork, ends[k], secs - lead + multi_stagger() * float(k), colour, arc * (1.0 - split), lead)
	return secs


func _slot_centre(slot: StageSlot) -> Vector2:
	return slot.position + slot.size / 2.0


# One spark (and its trail) arcing `arc` px high from `start` to `end` over
# `secs`, after `delay`.
func _fly_spark(start: Vector2, end: Vector2, secs: float, colour: Color, arc: float, delay: float = 0.0) -> void:
	var fx := item_fx()
	var spark_size: float = float(fx.get("sparkSizePx", 4.0))
	var ghosts: int = 0 if reduced_motion() else int(fx.get("trailCount", 0))
	for i in range(ghosts + 1):
		var rect := ColorRect.new()
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.z_index = 4
		rect.color = colour
		rect.size = Vector2.ONE * spark_size
		rect.modulate.a = 1.0 if i == 0 else 0.5 / float(i)
		rect.visible = i == 0 and delay <= 0.0
		_slot_layer.add_child(rect)
		var fly := func(t: float) -> void:
			rect.position = start.lerp(end, t) + Vector2(0.0, -sin(t * PI) * arc) - rect.size / 2.0
		fly.call(0.0)
		var tween := rect.create_tween()
		var wait: float = delay + (fx_seconds(float(fx.get("trailGapSeconds", 0.03))) * float(i) if i > 0 else 0.0)
		if wait > 0.0:
			tween.tween_interval(wait)
			tween.tween_callback(func(): rect.visible = true)
		tween.tween_method(fly, 0.0, 1.0, secs)
		tween.tween_callback(rect.queue_free)


# Prophet's Breath launch: a wobbling 1px cyan ribbon drifts from `from_slot`
# through each stop in `stops` in turn (an ally's gift stops at the player,
# then the enemy band's centre). Returns the seconds until it lands (0 when
# nothing plays).
func play_sight_ribbon(from_slot: StageSlot, stops: Array[Vector2]) -> float:
	var fx := sight_fx()
	var leg: float = fx_seconds(float(fx.get("legSeconds", 0.0)))
	if leg <= 0.0 or from_slot == null or stops.is_empty() or reduced_motion() or _slot_layer == null or not _slot_layer.is_inside_tree():
		return 0.0
	var path: Array[Vector2] = [from_slot.position + from_slot.size / 2.0]
	path.append_array(stops)
	var line := Line2D.new()
	line.width = float(fx.get("ribbonThicknessPx", 1.0))
	line.default_color = rgb(fx.get("ribbonColour", []))
	line.z_index = 4
	_slot_layer.add_child(line)
	var legs := path.size() - 1
	var tween := line.create_tween()
	tween.tween_method(_draw_sight_ribbon.bind(line, path, fx), 0.0, float(legs), leg * legs)
	tween.tween_callback(line.queue_free)
	return leg * legs


# One frame of the ribbon: its head `progress` legs along `path`, the tail a
# ribbonTailFraction of a leg behind, each point offset by a sine wobble.
func _draw_sight_ribbon(progress: float, line: Line2D, path: Array[Vector2], fx: Dictionary) -> void:
	var count := maxi(2, int(fx.get("ribbonPoints", 12)))
	var tail := maxf(0.0, progress - float(fx.get("ribbonTailFraction", 0.5)))
	var wobble: float = float(fx.get("wobblePx", 0.0))
	var cycles: float = float(fx.get("wobbleCycles", 1.0))
	line.clear_points()
	for i in range(count):
		var along := lerpf(tail, progress, float(i) / float(count - 1))
		var leg := mini(int(along), path.size() - 2)
		var a: Vector2 = path[leg]
		var b: Vector2 = path[leg + 1]
		var dir := (b - a).normalized()
		var point := a.lerp(b, along - float(leg))
		line.add_point(point + Vector2(-dir.y, dir.x) * sin(along * TAU * cycles) * wobble)


# A furious fighter's friendly-fire tell: a magenta line from `from_slot` to
# `to_slot` for a couple of frames, just before the swing.
func play_fury_line(from_slot: StageSlot, to_slot: StageSlot) -> void:
	var fx := anger_fx()
	var secs: float = fx_seconds(float(fx.get("lineSeconds", 0.0)))
	if secs <= 0.0 or from_slot == null or to_slot == null or _slot_layer == null or not _slot_layer.is_inside_tree():
		return
	var line := Line2D.new()
	line.width = float(fx.get("lineThicknessPx", 2.0))
	line.default_color = rgb(fx.get("lineColour", []))
	line.z_index = 4
	line.add_point(from_slot.position + from_slot.size / 2.0)
	line.add_point(to_slot.position + to_slot.size / 2.0)
	_slot_layer.add_child(line)
	line.create_tween().tween_callback(line.queue_free).set_delay(secs)


# Where the last Black Hole hung (stage px), or Vector2.INF before one.
func singularity_point() -> Vector2:
	return _singularity


# Black Hole throw: a dark bead with an orange rim lifts from `from_slot` to
# the middle of `targets` (enemy slots) and hangs; the warp then plays on its
# own timeline (pinch, lean, flash, pop). Returns the seconds until the warp
# lands, so the caller can hold back what follows (0 when nothing plays).
func play_black_hole(from_slot: StageSlot, targets: Array) -> float:
	var fx: Dictionary = removal_fx().get("blackHole", {})
	if from_slot == null or targets.is_empty() or _slot_layer == null or not _slot_layer.is_inside_tree():
		return 0.0
	var lift: float = fx_seconds(float(fx.get("liftSeconds", 0.0)))
	var hang: float = fx_seconds(float(fx.get("hangSeconds", 0.0)))
	var warp: float = fx_seconds(float(fx.get("warpSeconds", 0.0)))
	var start: Vector2 = from_slot.position + from_slot.size / 2.0
	var centre := Vector2.ZERO
	for slot in targets:
		centre += slot.position + slot.size / 2.0
	centre /= float(targets.size())
	_singularity = centre
	var bead_size: float = float(fx.get("beadSizePx", 10.0))
	var bead_style := StyleBoxFlat.new()
	bead_style.bg_color = rgb(fx.get("beadColour", []))
	bead_style.border_color = rgb(fx.get("rimColour", []))
	bead_style.set_border_width_all(2)
	bead_style.set_corner_radius_all(roundi(bead_size / 2.0))
	var bead := Panel.new()
	bead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bead.z_index = 4
	bead.size = Vector2.ONE * bead_size
	bead.add_theme_stylebox_override("panel", bead_style)
	_slot_layer.add_child(bead)
	var fly := func(t: float) -> void:
		bead.position = start.lerp(centre, t) + Vector2(0.0, -sin(t * PI) * float(item_fx().get("arcPx", 14.0))) - bead.size / 2.0
	fly.call(0.0)
	var tween := bead.create_tween()
	tween.tween_method(fly, 0.0, 1.0, lift)
	tween.tween_interval(hang)
	tween.tween_callback(_black_hole_warp.bind(targets, centre, warp, fx))
	tween.tween_interval(warp)
	tween.tween_callback(_black_hole_pop.bind(centre, fx))
	tween.tween_callback(bead.queue_free)
	return lift + hang


# The inward warp: every target hit-flashes; the backdrop pinches toward the
# centre and each target leans toward it and stretches (both drop under reduced
# motion), then returns.
func _black_hole_warp(targets: Array, centre: Vector2, warp: float, fx: Dictionary) -> void:
	for slot in targets:
		if is_instance_valid(slot):
			slot.flash_hit()
	if reduced_motion() or warp <= 0.0 or not is_inside_tree():
		return
	var mat := _pinch_rect.material as ShaderMaterial
	var origin: Vector2 = get_global_transform_with_canvas().origin
	var viewport_size: Vector2 = get_viewport_rect().size
	mat.set_shader_parameter("centre", (origin + centre) / viewport_size)
	mat.set_shader_parameter("aspect", Vector2(viewport_size.x / viewport_size.y, 1.0))
	mat.set_shader_parameter("strength", 0.0)
	_pinch_rect.size = size
	_pinch_rect.visible = true
	var pinch := create_tween()
	pinch.tween_method(func(v: float): mat.set_shader_parameter("strength", v), 0.0, float(fx.get("pinchPct", 0.0)) / 100.0, warp * 0.5)
	pinch.tween_method(func(v: float): mat.set_shader_parameter("strength", v), float(fx.get("pinchPct", 0.0)) / 100.0, 0.0, warp * 0.5)
	pinch.tween_callback(func(): _pinch_rect.visible = false)
	var lean: float = float(fx.get("leanDegrees", 0.0))
	var stretch: float = 1.0 + float(fx.get("stretchPct", 0.0)) / 100.0
	for slot in targets:
		if not is_instance_valid(slot):
			continue
		var dir: float = signf(centre.x - (slot.position.x + slot.size.x * 0.5))
		slot.pivot_offset = Vector2(slot.size.x * 0.5, slot.size.y)
		var lean_tween: Tween = slot.create_tween()
		lean_tween.tween_property(slot, "rotation_degrees", dir * lean, warp * 0.5)
		lean_tween.parallel().tween_property(slot, "scale", Vector2(1.0, stretch), warp * 0.5)
		lean_tween.tween_property(slot, "rotation_degrees", 0.0, warp * 0.5)
		lean_tween.parallel().tween_property(slot, "scale", Vector2.ONE, warp * 0.5)


# The outward pop that closes the warp: one ring bursts from the singularity
# and the stage shakes.
func _black_hole_pop(centre: Vector2, fx: Dictionary) -> void:
	var secs: float = fx_seconds(float(fx.get("popSeconds", 0.0)))
	if secs > 0.0 and _slot_layer != null and _slot_layer.is_inside_tree():
		var ring := RingFx.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.z_index = 4
		ring.colour = rgb(fx.get("rimColour", []))
		ring.line_width = float(item_fx().get("ringWidthPx", 3.0))
		ring.size = Vector2.ONE * float(fx.get("popRadiusPx", 30.0)) * 2.0
		ring.position = centre - ring.size / 2.0
		ring.radius = ring.size.x / 2.0
		_slot_layer.add_child(ring)
		var tween := ring.create_tween()
		tween.tween_property(ring, "modulate:a", 0.0, secs)
		tween.tween_callback(ring.queue_free)
	shake(0, 0, float(fx.get("shakeScale", 1.0)))


const _HIT_STOP_TIME_SCALE := 0.05


# Freezes the stage (tweens, timers) for `seconds` of real time at a heavy land.
func hit_stop(seconds: float) -> void:
	seconds = fx_seconds(seconds)
	if seconds <= 0.0 or reduced_motion() or not is_inside_tree():
		return
	Engine.time_scale = _HIT_STOP_TIME_SCALE
	get_tree().create_timer(seconds, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)


static func _beat_target(beat: Dictionary) -> Dictionary:
	var target_type: String = beat.get("targetType", "")
	var target_index: int = -1 if target_type == "player" else int(beat.get("targetIndex", -1))
	return { "type": target_type, "index": target_index }


func _build() -> void:
	custom_minimum_size = Vector2(STAGE_WIDTH, 0.0)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	if size.y <= 0.0:
		size = Vector2(STAGE_WIDTH, STAGE_HEIGHT)

	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = STAGE_DEFAULT_FILL
	add_theme_stylebox_override("panel", frame_style)

	_stage_shake_layer = Control.new()
	_stage_shake_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage_shake_layer)

	# Edge-to-edge, no frame border (vision §2.1).
	_backdrop_fill = ColorRect.new()
	_backdrop_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_shake_layer.add_child(_backdrop_fill)

	_backdrop_texture = TextureRect.new()
	_backdrop_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Ignore the plate's native size, or its minimum size grows the rect past
	# the stage and the clip reads as a zoom-in.
	_backdrop_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop_texture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop_texture.visible = false
	_stage_shake_layer.add_child(_backdrop_texture)

	_pinch_rect = ColorRect.new()
	_pinch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pinch_rect.visible = false
	_pinch_rect.material = ShaderMaterial.new()
	(_pinch_rect.material as ShaderMaterial).shader = BLACK_HOLE_PINCH_SHADER
	_stage_shake_layer.add_child(_pinch_rect)

	_slot_layer = Control.new()
	_slot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_shake_layer.add_child(_slot_layer)

	_vignette = _build_vignette()
	_stage_shake_layer.add_child(_vignette)
	_rewind_fx = _build_rewind_fx()
	add_child(_rewind_fx)
	_place_rewind_label()
	_fit_layers_to_size()

	_templates = GameData.combat_templates()
	_load_default_animations()
	_load_template_idle_animations()
	_load_template_action_animations()
	_load_effect_animations()


func _load_default_animations() -> void:
	var attack := _load_action_keyposes("default", "attack", ATTACK_KEYPOSE_COUNT)
	_default_attack_keyposes = attack["frames"]
	_default_attack_fps = attack["fps"]

	var hit := _load_action_keyposes("default", "hit", HIT_KEYPOSE_COUNT)
	_default_hit_keyposes = hit["frames"]
	_default_hit_fps = hit["fps"]

	var ko := _load_action_keyposes("default", "ko", KO_KEYPOSE_COUNT)
	_default_ko_keyposes = ko["frames"]
	_default_ko_fps = ko["fps"]
func _load_template_idle_animations() -> void:
	_idle_frames_by_template = {}
	for key in _templates.keys():
		_idle_frames_by_template[key] = _load_animation_frames(key, "idle")
func _load_template_action_animations() -> void:
	_attack_keyposes_by_template = {}
	_hit_keyposes_by_template = {}
	_ko_keyposes_by_template = {}
	_cast_keyposes_by_template = {}
	_throw_keyposes_by_template = {}
	for key in _templates.keys():
		_attack_keyposes_by_template[key] = _load_action_keyposes(key, "attack", ATTACK_KEYPOSE_COUNT)
		_hit_keyposes_by_template[key] = _load_action_keyposes(key, "hit", HIT_KEYPOSE_COUNT)
		_ko_keyposes_by_template[key] = _load_action_keyposes(key, "ko", KO_KEYPOSE_COUNT)
		_cast_keyposes_by_template[key] = _load_action_keyposes(key, "cast", HIT_KEYPOSE_COUNT)
		_throw_keyposes_by_template[key] = _load_action_keyposes(key, "throw", THROW_KEYPOSE_COUNT)
# An entry with "variants" ([entry, ...]) holds alternative poses for the
# same action; "frames"/"fps" mirror the first variant for fallback checks.
func _load_action_keyposes(template_key: String, key: String, count: int) -> Dictionary:
	var entry: Dictionary = _templates.get(template_key, {}).get(key, {})
	if entry.has("variants"):
		var variants: Array = []
		for variant in entry["variants"]:
			var loaded_variant := _load_sheet_frames(variant)
			if not loaded_variant["frames"].is_empty():
				variants.append({ "frames": _select_action_keyposes(loaded_variant["frames"], count), "fps": loaded_variant["fps"] })
		if variants.is_empty():
			return { "frames": _empty_idle_frames, "fps": 0.0, "variants": variants }
		return { "frames": variants[0]["frames"], "fps": variants[0]["fps"], "variants": variants }
	var loaded := _load_sheet_frames(entry)
	return { "frames": _select_action_keyposes(loaded["frames"], count), "fps": loaded["fps"] }
func _select_action_keyposes(frames: Array[Texture2D], count: int) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	if frames.is_empty() or count <= 0:
		return out
	if frames.size() <= count:
		return frames.duplicate()
	for i in range(count):
		var idx: int = 0 if count == 1 else int(round(float(i) * float(frames.size() - 1) / float(count - 1)))
		out.append(frames[idx])
	return out
# KO poses: the fighter's own KO art, else their own hurt pose, else their own
# idle pose (held for both fall steps); only a fighter with no art of their own
# falls as the default sprite. `resolved` is the plain resolve (own KO or default).
func _resolve_ko_keyposes(template_key: String, resolved: Dictionary) -> Dictionary:
	if not _ko_keyposes_by_template.get(template_key, {}).get("frames", _empty_idle_frames).is_empty():
		return resolved
	var pose: Texture2D = null
	var own_hit: Array = _hit_keyposes_by_template.get(template_key, {}).get("frames", _empty_idle_frames)
	var own_idle: Array = _idle_frames_by_template.get(template_key, {}).get("frames", _empty_idle_frames)
	if not own_hit.is_empty():
		pose = own_hit[0]
	elif not own_idle.is_empty():
		pose = own_idle[0]
	if pose == null:
		return resolved
	var frames: Array[Texture2D] = [pose, pose]
	return { "frames": frames, "fps": _default_ko_fps }
func _resolve_action_keyposes(by_template: Dictionary, template_key: String, default_frames: Array[Texture2D], default_fps: float) -> Dictionary:
	var entry: Dictionary = by_template.get(template_key, {})
	var frames: Array[Texture2D] = entry.get("frames", _empty_idle_frames)
	if frames.is_empty():
		return { "frames": default_frames, "fps": default_fps }
	return { "frames": frames, "fps": entry.get("fps", 0.0) }

func _load_animation_frames(template_key: String, key: String) -> Dictionary:
	var entry: Dictionary = _templates.get(template_key, {}).get(key, {})
	return _load_sheet_frames(entry)
# An entry is either one horizontal sheet ({image, frameCount}) or
# separate single-pose files ({images: [...]}), one frame each.
func _load_sheet_frames(entry: Dictionary) -> Dictionary:
	var image_path: String = entry.get("image", "")
	var frame_count: int = entry.get("frameCount", 0)
	var empty: Array[Texture2D] = []
	if entry.has("images"):
		var posed: Array[Texture2D] = []
		for path in sheet_paths(entry):
			posed.append(TexturePrefetch.take(path))
		return { "frames": posed, "fps": entry.get("fps", 0.0) }
	if sheet_paths(entry).is_empty():
		return { "frames": empty, "fps": entry.get("fps", 0.0) }

	var sheet: Texture2D = TexturePrefetch.take(image_path)
	var frame_width := sheet.get_width() / frame_count
	var frame_height := sheet.get_height()
	var frames: Array[Texture2D] = []
	for i in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i * frame_width, 0, frame_width, frame_height)
		frames.append(atlas)

	return { "frames": frames, "fps": entry.get("fps", 0.0) }
func _load_effect_animations() -> void:
	_effect_frames_by_key = {}
	var effects: Dictionary = GameData.COMBAT_VISUALS.get("effects", {})
	for key in effects.keys():
		if not str(key).begins_with("_"):
			_effect_frames_by_key[key] = _load_sheet_frames(effects[key])


# The loadable files an animation entry draws from: its posed `images`, or its
# one sheet `image` when frameCount >= 1. Missing files are left out.
static func sheet_paths(entry: Dictionary) -> Array:
	var paths: Array = []
	if entry.has("images"):
		for path in entry["images"]:
			if ResourceLoader.exists(path):
				paths.append(path)
		return paths
	var image_path: String = entry.get("image", "")
	if not image_path.is_empty() and int(entry.get("frameCount", 0)) >= 1 and ResourceLoader.exists(image_path):
		paths.append(image_path)
	return paths


# Vision §2.1 backdrop image: the location plate, else the context plate;
# "" when neither loads (the palette fill shows).
static func backdrop_path(context: String, location_key: String) -> String:
	var image_path: String = GameData.COMBAT_VISUALS.get("locationBackdrops", {}).get(location_key, {}).get("image", "")
	if image_path.is_empty() or not ResourceLoader.exists(image_path):
		image_path = GameData.COMBAT_VISUALS.get("backdrops", {}).get(context, {}).get("image", "")
	return image_path if not image_path.is_empty() and ResourceLoader.exists(image_path) else ""


# Starts background loads of everything the stage loads when it builds -- every
# template pose and effect sheet -- plus the backdrop each context would show
# at any of `location_keys`. The stage collects them through TexturePrefetch.
static func prefetch_art(location_keys: Array) -> void:
	var paths: Array = []
	var templates: Dictionary = GameData.combat_templates()
	for template_key in templates:
		for pose in SPRITE_POSES:
			var entry: Dictionary = templates[template_key].get(pose, {})
			for variant in entry.get("variants", []):
				paths.append_array(sheet_paths(variant))
			paths.append_array(sheet_paths(entry))
	var effects: Dictionary = GameData.COMBAT_VISUALS.get("effects", {})
	for key in effects:
		if not str(key).begins_with("_"):
			paths.append_array(sheet_paths(effects[key]))
	for context in GameData.COMBAT_VISUALS.get("backdrops", {}):
		for location_key in location_keys:
			paths.append(backdrop_path(str(context), str(location_key)))
	TexturePrefetch.request(paths)


# Vision §2.1 lookup: location plate -> context plate -> palette fill.
func _sync_backdrop(context: String, location_key: String) -> void:
	var image_path := backdrop_path(context, location_key)
	if not image_path.is_empty():
		_backdrop_texture.texture = TexturePrefetch.take(image_path)
		_backdrop_texture.visible = true
		_backdrop_fill.visible = false
	else:
		var entry: Dictionary = GameData.COMBAT_VISUALS.get("backdrops", {}).get(context, {})
		_backdrop_fill.color = GameData.PALETTE.get(entry.get("fallbackColor", ""), STAGE_DEFAULT_FILL)
		_backdrop_fill.visible = true
		_backdrop_texture.visible = false
func _enemy_display_entries(enemies: Array, selection: Dictionary) -> Array:
	var display: Array = []
	var is_enemy_selected: bool = selection["type"] == "enemy"
	for i in range(enemies.size()):
		if not enemies[i]["koed"]:
			var enemy: Dictionary = enemies[i]
			display.append({ "name": enemy["name"], "isFocused": is_enemy_selected and i == selection["index"], "index": i, "templateKey": enemy_template_key(enemy), "fighterId": _enemy_fighter_id(enemy, i) })
			if display.size() >= Combat.SQUAD_MAX:
				break
	return display
static func enemy_template_key(enemy: Dictionary) -> String:
	if enemy.get("isMugging", false):
		return "mugger"
	if enemy.has("variant"):
		return enemy["variant"]
	var name: String = enemy.get("name", "")
	for key in GameData.ENEMY_RAID_GUARDS.keys():
		if GameData.ENEMY_RAID_GUARDS[key].get("name", "") == name:
			return key
	if GameData.ENEMY_HOME_RAID_RAIDER.get("name", "") == name:
		return "homeRaidRaider"
	return ""
# A KO'd player leaves the band like a KO'd ally, freeing the place a
# reinforcement takes.
func _player_display_entries(player: Dictionary, allies: Array, selection: Dictionary, player_koed: bool = false) -> Array:
	var display: Array = []
	if not player_koed:
		display.append({ "name": "You", "isFocused": selection["type"] == "player", "index": -1, "templateKey": player.get("model", ""), "fighterId": "player" })
	var is_ally_selected: bool = selection["type"] == "ally"
	for i in range(allies.size()):
		if not allies[i]["koed"]:
			display.append({ "name": allies[i]["name"], "isFocused": is_ally_selected and i == selection["index"], "index": i, "templateKey": allies[i].get("contactId", ""), "fighterId": _ally_fighter_id(allies[i]) })
			if display.size() >= Combat.SQUAD_MAX:
				break
	return display
func _sync_band(pool: Dictionary, display_entries: Array, side: String) -> void:
	var live_keys: Dictionary = {}
	for entry in display_entries:
		live_keys[entry["index"]] = true
	for key in pool.keys().duplicate():
		if not live_keys.has(key):
			var stale: StageSlot = pool[key]
			_slot_layer.remove_child(stale)
			stale.queue_free()
			pool.erase(key)

	var template_occurrence: Dictionary = {}
	for i in range(display_entries.size()):
		var entry: Dictionary = display_entries[i]
		var key = entry["index"]
		var slot: StageSlot
		var fighter_id: String = entry.get("fighterId", "")
		# A different fighter now holds this place (a reinforcement took a KO'd
		# fighter's index): replace the slot rather than re-skin it.
		if pool.has(key) and pool[key].get_meta("fighter_id", fighter_id) != fighter_id:
			var replaced: StageSlot = pool[key]
			_entering.erase(replaced)
			_slot_layer.remove_child(replaced)
			replaced.queue_free()
			pool.erase(key)
		if pool.has(key):
			slot = pool[key]
		else:
			slot = StageSlot.new()
			# STOP (not IGNORE, §2.2 amendment) -- a tap on a sprite now
			# selects it, the same gesture as tapping its strip card.
			slot.mouse_filter = Control.MOUSE_FILTER_STOP
			slot.set_side(side)
			slot.gui_input.connect(_on_slot_gui_input.bind(side, key))
			_slot_layer.add_child(slot)
			pool[key] = slot
			slot.set_meta("fighter_id", fighter_id)
			var waiting: StageSlot = _reserve_slots[side].get(fighter_id)
			if waiting != null:
				_entering[slot] = Rect2(waiting.position, waiting.size)
		slot.combatant_name = entry["name"]
		slot.fill_color = _placeholder_color(entry["name"])
		slot.is_focused = entry["isFocused"]
		slot.queue_redraw()
		slot._overlay.queue_redraw()

		var template_key: String = entry.get("templateKey", "")
		var occurrence: int = template_occurrence.get(template_key, 0)
		template_occurrence[template_key] = occurrence + 1
		slot.set_mirror_extra(not template_key.is_empty() and occurrence % 2 == 1)
		var default_idle: Dictionary = _idle_frames_by_template.get("default", {})
		var idle := _resolve_action_keyposes(_idle_frames_by_template, template_key, default_idle.get("frames", _empty_idle_frames), default_idle.get("fps", 0.0))
		slot.set_idle_animation(idle["frames"], idle["fps"])
		slot.set_figure_box(_figure_box_for(idle["frames"]))
		for action in [
			[_attack_keyposes_by_template, _default_attack_keyposes, _default_attack_fps, slot.set_attack_animation],
			[_hit_keyposes_by_template, _default_hit_keyposes, _default_hit_fps, slot.set_hit_animation],
			[_ko_keyposes_by_template, _default_ko_keyposes, _default_ko_fps, slot.set_ko_animation],
			[_cast_keyposes_by_template, _empty_idle_frames, 0.0, slot.set_cast_animation],
			[_throw_keyposes_by_template, _empty_idle_frames, 0.0, slot.set_throw_animation],
		]:
			var resolved: Dictionary = _resolve_action_keyposes(action[0], template_key, action[1], action[2])
			if action[0] == _ko_keyposes_by_template:
				resolved = _resolve_ko_keyposes(template_key, resolved)
			var setter: Callable = action[3]
			setter.call(resolved["frames"], resolved["fps"])
		slot.set_attack_variants(_attack_keyposes_by_template.get(template_key, {}).get("variants", []))


static func _enemy_fighter_id(enemy: Dictionary, index: int) -> String:
	return "e%s" % str(enemy.get("rid", "%s#%d" % [enemy.get("name", ""), index]))


static func _ally_fighter_id(ally: Dictionary) -> String:
	return "a%s" % str(ally.get("contactId", ally.get("name", "")))


# Reserve config from data/combat_visuals.json stage.reserve.
static func _reserve_config() -> Dictionary:
	return GameData.COMBAT_VISUALS.get("stage", {}).get("reserve", {})


# Up to maxVisible small distant sprites per side in queue order along the
# outer edge, then the "+N" overflow label. Returns { "rects": [...],
# "label": Rect2 } -- the label rect is empty when nothing overflows.
static func reserve_layout(count: int, side: String, stage_size: Vector2, top_clearance: float) -> Dictionary:
	var cfg := _reserve_config()
	var max_visible: int = int(cfg.get("maxVisible", 3))
	var zone_top: float = top_clearance + SELECTION_ARROW_CLEARANCE
	var zone: float = maxf(0.0, stage_size.y * (1.0 - FLOOR_MARGIN_RATIO) - zone_top)
	var height: float = zone * float(cfg.get("heightRatio", 0.2))
	var bottom: float = zone_top + zone * float(cfg.get("bottomRatio", 0.4))
	var width: float = height * SLOT_ASPECT
	var step: float = width * float(cfg.get("stepXOfWidth", 0.9))
	var margin: float = float(cfg.get("edgeMargin", 6.0))
	var rects: Array[Rect2] = []
	var shown: int = mini(count, max_visible)
	var is_enemy := side == "enemy"
	for i in range(shown):
		var x: float = (stage_size.x - margin - width - i * step) if is_enemy else (margin + i * step)
		rects.append(Rect2(Vector2(x, bottom - height), Vector2(width, height)))
	var label := Rect2()
	if count > shown:
		var lx: float = (stage_size.x - margin - width - shown * step) if is_enemy else (margin + shown * step)
		label = Rect2(Vector2(lx, bottom - height * 0.5), Vector2(width, height * 0.5))
	return { "rects": rects, "label": label }


# Creates/removes the waiting-fighter sprites for one side and lays them out.
# `ids` are the queued fighters' ids in queue order, `fighters` their entries.
func _sync_reserves(side: String, ids: Array, fighters: Array, template_field: String) -> void:
	var pool: Dictionary = _reserve_slots[side]
	var shown: int = mini(ids.size(), int(_reserve_config().get("maxVisible", 3)))
	var wanted: Dictionary = {}
	for i in range(shown):
		wanted[ids[i]] = true
	for id in pool.keys().duplicate():
		if not wanted.has(id):
			var stale: StageSlot = pool[id]
			_slot_layer.remove_child(stale)
			stale.queue_free()
			pool.erase(id)
	var layout := reserve_layout(ids.size(), side, size, _top_clearance)
	var rects: Array = layout["rects"]
	var alpha: float = float(_reserve_config().get("alpha", 0.75))
	var order: Array = []
	for i in range(shown):
		var id: String = ids[i]
		var fighter: Dictionary = fighters[i]
		var slot: StageSlot = pool.get(id)
		if slot == null:
			slot = StageSlot.new()
			slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.set_side(side)
			_slot_layer.add_child(slot)
			pool[id] = slot
			var template_key: String = enemy_template_key(fighter) if side == "enemy" else str(fighter.get(template_field, ""))
			var default_idle: Dictionary = _idle_frames_by_template.get("default", {})
			var idle := _resolve_action_keyposes(_idle_frames_by_template, template_key, default_idle.get("frames", _empty_idle_frames), default_idle.get("fps", 0.0))
			slot.combatant_name = fighter.get("name", "")
			slot.fill_color = _placeholder_color(slot.combatant_name)
			slot.set_idle_animation(idle["frames"], idle["fps"])
			slot.set_figure_box(_figure_box_for(idle["frames"]))
		slot.modulate.a = alpha
		slot.custom_minimum_size = rects[i].size
		slot.size = rects[i].size
		slot.position = rects[i].position
		slot.layout_figure()
		order.append(id)
	_reserve_order[side] = order
	_reserve_overflow[side] = ids.size() - shown

	var label: Label = _reserve_labels.get(side)
	if label == null:
		label = Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		label.add_theme_constant_override("outline_size", 4)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_slot_layer.add_child(label)
		_reserve_labels[side] = label
	label.visible = ids.size() > shown
	label.text = "+%d" % (ids.size() - shown)
	label.position = layout["label"].position
	label.size = layout["label"].size
	_sort_slots_by_depth()


static func intro_config() -> Dictionary:
	return GameData.COMBAT_VISUALS.get("intro", {})


# Fighters in arrival order: front slot first, player and enemy sides alternating.
func _intro_fighters() -> Array:
	var out: Array = []
	for i in range(maxi(_player_order.size(), _enemy_order.size())):
		if i < _player_order.size() and _player_slots.has(_player_order[i]):
			out.append({ "slot": _player_slots[_player_order[i]], "side": "player" })
		if i < _enemy_order.size() and _enemy_slots.has(_enemy_order[i]):
			out.append({ "slot": _enemy_slots[_enemy_order[i]], "side": "enemy" })
	return out


# Parks the backdrop faded and zoomed, every fighter off-screen and the
# reserves invisible, ready for start_intro(). Call after sync().
func prepare_intro() -> void:
	if _slot_layer == null:
		return
	var cfg := intro_config()
	_intro_active = true
	_intro_finals = []
	for plate in [_backdrop_fill, _backdrop_texture]:
		plate.modulate.a = 0.0
		plate.pivot_offset = size * 0.5
		plate.scale = Vector2.ONE * float(cfg["zoomFrom"])
	var margin := float(cfg["offscreenMarginPx"])
	for fighter in _intro_fighters():
		var slot: StageSlot = fighter["slot"]
		var final_x := slot.position.x
		slot.position.x = -slot.size.x - margin if fighter["side"] == "player" else size.x + margin
		_intro_finals.append({ "slot": slot, "x": final_x, "side": fighter["side"] })
	_intro_fades = []
	for side in ["player", "enemy"]:
		for slot in _reserve_slots[side].values():
			_intro_fades.append({ "node": slot, "alpha": slot.modulate.a })
		var label: Label = _reserve_labels.get(side)
		if label != null:
			_intro_fades.append({ "node": label, "alpha": label.modulate.a })
	for fade in _intro_fades:
		fade["node"].modulate.a = 0.0


# Plays the stage-up and fighter entrance from prepare_intro(), `time_scale`
# multiplying every duration; emits intro_finished at the last fade.
func start_intro(time_scale: float) -> void:
	if not _intro_active:
		intro_finished.emit()
		return
	var cfg := intro_config()
	var up := float(cfg["stageUp"]) * time_scale
	var enter := float(cfg["enter"]) * time_scale
	var stagger := float(cfg["stagger"]) * time_scale
	_intro_tween = create_tween().set_parallel(true)
	for plate in [_backdrop_fill, _backdrop_texture]:
		_intro_tween.tween_property(plate, "modulate:a", 1.0, up)
		_intro_tween.tween_property(plate, "scale", Vector2.ONE, up)
	var land_end := up
	for n in range(_intro_finals.size()):
		var slot: StageSlot = _intro_finals[n]["slot"]
		# The player's band enters together; enemies follow in stagger order.
		var delay := up + (0.0 if _intro_finals[n]["side"] == "player" else (n + 1) * stagger)
		_intro_tween.tween_property(slot, "position:x", _intro_finals[n]["x"], enter).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_intro_tween.tween_callback(_land_fighter.bind(slot, time_scale)).set_delay(delay + enter)
		land_end = maxf(land_end, delay + enter)
	var fade := float(cfg["reserveFade"]) * time_scale
	for entry in _intro_fades:
		_intro_tween.tween_property(entry["node"], "modulate:a", entry["alpha"], fade).set_delay(land_end)
	_intro_tween.finished.connect(finish_intro)


# Jumps to the post-intro stage (also the intro's natural end); idempotent.
func finish_intro() -> void:
	if not _intro_active:
		return
	_intro_active = false
	if _intro_tween != null and _intro_tween.is_valid():
		_intro_tween.kill()
	_intro_tween = null
	for tween in _intro_extra_tweens:
		if tween.is_valid():
			tween.kill()
	_intro_extra_tweens = []
	for dust in _intro_dust:
		if is_instance_valid(dust):
			dust.queue_free()
	_intro_dust = []
	for plate in [_backdrop_fill, _backdrop_texture]:
		plate.modulate.a = 1.0
		plate.scale = Vector2.ONE
	for entry in _intro_finals:
		var slot: StageSlot = entry["slot"]
		if is_instance_valid(slot):
			slot.position.x = entry["x"]
			slot.scale = Vector2.ONE
	for entry in _intro_fades:
		if is_instance_valid(entry["node"]):
			entry["node"].modulate.a = entry["alpha"]
	_intro_finals = []
	_intro_fades = []
	intro_finished.emit()


func is_intro_active() -> bool:
	return _intro_active


# One-frame squash and a dust puff under a fighter as it lands.
func _land_fighter(slot: StageSlot, time_scale: float) -> void:
	if not is_instance_valid(slot) or not _intro_active:
		return
	var cfg := intro_config()
	var hold := float(cfg["squashHold"]) * time_scale
	slot.pivot_offset = Vector2(slot.size.x * 0.5, slot.size.y)
	var squash := slot.create_tween()
	_intro_extra_tweens.append(squash)
	squash.tween_property(slot, "scale", Vector2(float(cfg["squashX"]), float(cfg["squashY"])), hold)
	squash.tween_property(slot, "scale", Vector2.ONE, hold)
	var puff_size := float(cfg["dustSizePx"])
	var rise := float(cfg["dustRisePx"])
	var fade := float(cfg["dustFade"]) * time_scale
	var feet := Vector2(slot.position.x + slot.size.x * 0.5, slot.position.y + slot.size.y)
	for dir in [-1.0, 1.0]:
		var puff := ColorRect.new()
		puff.mouse_filter = Control.MOUSE_FILTER_IGNORE
		puff.color = Color(0.82, 0.8, 0.74, 0.6)
		puff.size = Vector2.ONE * puff_size
		puff.position = feet + Vector2(dir * puff_size - puff_size * 0.5, -puff_size)
		_slot_layer.add_child(puff)
		_intro_dust.append(puff)
		var tween := puff.create_tween().set_parallel(true)
		_intro_extra_tweens.append(tween)
		tween.tween_property(puff, "position:y", puff.position.y - rise, fade)
		tween.tween_property(puff, "modulate:a", 0.0, fade)
		tween.finished.connect(puff.queue_free)


# Slides each slot whose fighter was just waiting from its reserve place to
# its active place.
func _start_entries() -> void:
	var duration: float = float(_reserve_config().get("entryDuration", 0.35))
	for slot in _entering.keys():
		var from: Rect2 = _entering[slot]
		var to := Rect2(slot.position, slot.size)
		if not slot.is_inside_tree() or duration <= 0.0:
			continue
		var tween: Tween = slot.create_tween()
		tween.tween_method(func(t: float) -> void:
			slot.position = from.position.lerp(to.position, t)
			slot.size = from.size.lerp(to.size, t)
			slot.layout_figure(), 0.0, 1.0, duration)
	_entering.clear()


func _layout_all_slots() -> void:
	for group in [[_player_slots, _player_order, "player"], [_enemy_slots, _enemy_order, "enemy"]]:
		var pool: Dictionary = group[0]
		var order: Array = group[1]
		var rects := group_rects(order.size(), group[2], size, _top_clearance, configured_sprite_scale())
		for i in range(order.size()):
			var slot: StageSlot = pool.get(order[i])
			if slot == null:
				continue
			slot.custom_minimum_size = rects[i].size
			slot.size = rects[i].size
			slot.position = rects[i].position
			slot.layout_figure()
	_sort_slots_by_depth()


# Nearer (lower bottom edge) slots draw last, so they sit over farther ones
# and win taps where rects overlap.
func _sort_slots_by_depth() -> void:
	var slots: Array = _slot_layer.get_children()
	slots.sort_custom(func(a: Control, b: Control) -> bool: return a.position.y + a.size.y < b.position.y + b.size.y)
	for i in range(slots.size()):
		_slot_layer.move_child(slots[i], i)


static func configured_sprite_scale() -> float:
	return float(GameData.COMBAT_VISUALS.get("stage", {}).get("spriteScale", 1.0))


# Stage-space rects for one group, front slot first. Slot heights are the base
# zone ratios times sprite_scale; a group with a rank rising above
# the staging zone is lowered as a whole (never past the floor). The group's
# bounding box is centred on its anchor so a lone combatant stands in its
# half, not at the edge.
static func group_rects(count: int, side: String, stage_size: Vector2, top_clearance: float, sprite_scale: float = 1.0) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if count <= 0:
		return rects
	var is_enemy := side == "enemy"
	var zone_top: float = top_clearance + SELECTION_ARROW_CLEARANCE
	var zone_bottom: float = stage_size.y * (1.0 - FLOOR_MARGIN_RATIO)
	var zone: float = maxf(0.0, zone_bottom - zone_top)
	var height: float = zone * (ENEMY_FRONT_HEIGHT_RATIO if is_enemy else FRIENDLY_FRONT_HEIGHT_RATIO) * sprite_scale
	var bottom: float = (zone_top + zone * ENEMY_FRONT_BOTTOM_RATIO) if is_enemy else zone_bottom
	var x := 0.0
	for i in range(count):
		var slot_size := Vector2(height * SLOT_ASPECT, height)
		# Built left-to-right from the front slot, then mirrored for enemies.
		rects.append(Rect2(Vector2(x, bottom - height), slot_size))
		x += slot_size.x * DEPTH_STEP_X_OF_WIDTH
		height *= DEPTH_STEP_SIZE_SCALE
		bottom -= zone * DEPTH_STEP_Y_RATIO

	var top: float = INF
	var lowest: float = 0.0
	for r in rects:
		top = minf(top, r.position.y)
		lowest = maxf(lowest, r.end.y)
	var drop: float = clampf(zone_top - top, 0.0, maxf(0.0, zone_bottom - lowest))
	for i in range(rects.size()):
		rects[i].position.y += drop

	var span: float = 0.0
	for r in rects:
		span = maxf(span, r.end.x)
	var anchor: float = stage_size.x * (ENEMY_ANCHOR_X_RATIO if is_enemy else FRIENDLY_ANCHOR_X_RATIO)
	var left: float = clampf(anchor - span / 2.0, 0.0, maxf(0.0, stage_size.x - span))
	for i in range(rects.size()):
		var local_x: float = span - rects[i].end.x if is_enemy else rects[i].position.x
		rects[i].position.x = left + local_x
	return rects


# Pixel rect of the visible figure within a frame (union over the idle
# frames), so slots size to the figure rather than the padded canvas. Falls
# back to the whole frame when pixels can't be read (headless renderer).
func _figure_box_for(frames: Array[Texture2D]) -> Rect2:
	if frames.is_empty():
		return Rect2()
	var key: int = frames[0].get_instance_id()
	if _figure_box_by_frame.has(key):
		return _figure_box_by_frame[key]
	var frame_size := Vector2(frames[0].get_width(), frames[0].get_height())
	var box := Rect2()
	for frame in frames:
		var image: Image = frame.get_image()
		if image == null or image.is_empty():
			box = Rect2()
			break
		var used := Rect2(image.get_used_rect())
		if used.has_area():
			box = used if not box.has_area() else box.merge(used)
	if not box.has_area():
		box = Rect2(Vector2.ZERO, frame_size)
	_figure_box_by_frame[key] = box
	return box


func _placeholder_color(key: String) -> Color:
	var index: int = int(abs(hash(key))) % _PLACEHOLDER_PALETTE.size()
	return _PLACEHOLDER_PALETTE[index]

func _build_vignette() -> Control:
	var vignette := TextureRect.new()
	vignette.texture = _vignette_texture()
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return vignette

func _vignette_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.32)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])

	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex
