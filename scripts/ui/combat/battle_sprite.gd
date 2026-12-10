extends EntitySprite
## In native battles, named industrial skins share a grounded image origin.
## Unmapped roster members retain their original, distinguishable actor silhouettes.
var art_height: float = 350
var available_width: float = 580
var _poses: Dictionary = {}
var _pose: String = "idle"
var _pose_time: float = 0
var _used := Rect2i()
var _pose_span: float = 1.0
static var _frame_bounds: Dictionary = {}
var _shot_anchor := Vector2(0.85, 0.45)
var _hit_anchor := Vector2(0.5, 0.52)
var _pose_elapsed: float = 0
var _fps: Dictionary = {}
var _freeze_left: float = 0
var weapon_style: String = ""
var _sensor: Texture2D
var _drone: Texture2D
var _pose_anchors: Dictionary = {}
const HERO_FOLDERS := {"ironclad":"s_01", "s_01":"s_01", "silent":"s_07", "s_07":"s_07", "defect":"m_21", "m_21":"m_21"}
const MELEE_ADVANCE := 0.14

func _init_hit_flash_material() -> void:
	_flash_mat = ShaderMaterial.new()
	_flash_mat.shader = preload("res://shaders/battle_actor_flash.gdshader")
	material = _flash_mat

func set_sprite(key: String, right: bool = true, factor: float = 1.0) -> void:
	super(key, right, factor)
	_poses.clear()
	_fps.clear()
	_pose = "idle"
	_pose_span = 1.0
	_sensor = null
	_drone = null
	_pose_anchors.clear()
	weapon_style = ""
	var folder := ""
	var is_hero: bool = HERO_FOLDERS.has(sprite_id)
	if is_hero:
		folder = "res://assets/characters/heroes/%s/" % HERO_FOLDERS[sprite_id]
	elif key in ["jaw_worm", "sentry", "pump_sentinel"]:
		folder = "res://assets/characters/enemies/normal/pump_sentinel/"
	else:
		return
	var spec: Dictionary = {}
	var config_path := folder + ("character.json" if is_hero else "unit.json")
	if FileAccess.file_exists(config_path):
		var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(config_path))
		if source is Dictionary:
			spec = source
	weapon_style = str(spec.get("weaponStyle", ""))
	if weapon_style == "mechanical":
		_drone = _frame_texture(folder + "drone.png")
		_sensor = _frame_texture(folder + "sensor.png")
	for pose: String in spec.get("poseAnchors", {}):
		var anchor: Array = spec.poseAnchors[pose]
		_pose_anchors[pose] = Vector2(anchor[0], anchor[1])
	var defaults: Dictionary = {"idle":"idle_1.png","attack_light":"attack_light_1.png","attack_heavy":"attack_heavy_1.png","skill":"skill_1.png","hurt":"hurt_1.png"} if is_hero else {"idle":"idle.png","attack_light":"attack.png","hurt":"hurt.png"}
	var source_poses: Dictionary = spec.get("poses", {})
	for slot: String in defaults:
		var source_key: String = "attack" if not is_hero and slot == "attack_light" else slot
		var source_slot: Variant = source_poses.get(source_key, defaults[slot])
		var files: Array = [defaults[slot]]
		if source_slot is Dictionary:
			files = source_slot.get("frames", files)
			_fps[slot] = float(source_slot.get("fps", 4))
		elif source_slot is String:
			files = [source_slot]
		var frames: Array[Texture2D] = []
		for filename: String in files:
			var path := folder + filename
			var texture := _frame_texture(path)
			if texture != null:
				frames.append(texture)
				var bounds: Rect2i = _opaque_bounds(path, texture)
				var center: float = texture.get_width() * 0.5
				_pose_span = maxf(_pose_span, 2 * maxf(center - bounds.position.x, bounds.end.x - center))
				if slot == "idle" and frames.size() == 1:
					_used = bounds
		if not frames.is_empty():
			_poses[slot] = frames
	if not _poses.has("idle"):
		_poses.clear()
		return
	var attack: Array = spec.get("attackAnchor", [0.85 if right else 0.18, 0.47])
	var hit: Array = spec.get("hitAnchor", [0.50, 0.51])
	_shot_anchor = Vector2(attack[0], attack[1])
	_hit_anchor = Vector2(hit[0], hit[1])

func _frame_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return ResourceLoader.load(path) as Texture2D
	if FileAccess.file_exists(path):
		var source := Image.load_from_file(path)
		if source != null and not source.is_empty():
			return ImageTexture.create_from_image(source)
	return null

func _opaque_bounds(path: String, texture: Texture2D) -> Rect2i:
	if not _frame_bounds.has(path):
		var pixels: Image = texture.get_image()
		_frame_bounds[path] = pixels.get_used_rect() if pixels != null else Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
	return _frame_bounds[path]

func _sprite_scale() -> float:
	return minf(art_height / maxf(1.0, _used.size.y), available_width / _pose_span)

func visible_height() -> float:
	return _used.size.y * _sprite_scale() if not _poses.is_empty() else entity_scale * 180.0 * _size_variant_mult()

func _draw_origin() -> Vector2:
	var idle: Texture2D = _poses.idle[0]
	return Vector2(-idle.get_width() * 0.5, -float(_used.end.y)) * _sprite_scale()

func _anchor(value: Vector2) -> Vector2:
	var idle: Texture2D = _poses.idle[0]
	return _anim_offset + _draw_origin() + value * idle.get_size() * _sprite_scale()

func get_hit_center_local() -> Vector2:
	return _anchor(_hit_anchor) if not _poses.is_empty() else super()

func attack_anchor_local() -> Vector2:
	return _anchor(_pose_anchors.get(_pose, _shot_anchor)) if not _poses.is_empty() else get_hit_center_local() + Vector2(45 if facing_right else -45, -15)

func _drone_rect() -> Rect2:
	var canvas: Vector2 = _poses.idle[0].get_size() * _sprite_scale()
	var top_left := Vector2(0.60, 0.03) * canvas
	var bob := Vector2(0, (cos(_time * PI / 0.92) - 1.0) * 1.5)
	var unit := canvas.x * 0.55 / 200.0
	return Rect2(_draw_origin() + top_left + bob + Vector2(32, 0) * unit, Vector2(168, 51) * unit)

func drone_emitter_local() -> Vector2:
	if _drone == null:
		return attack_anchor_local()
	var rect := _drone_rect()
	return rect.position + rect.size * Vector2(167.0 / 168.0, 35.0 / 51.0)

func _show_pose(key: String, seconds: float) -> void:
	_pose = key if _poses.has(key) else "idle"
	if weapon_style == "melee" and _pose in ["attack_light", "attack_heavy"] and get_parent() != null:
		# Bring the crossing blade in front of its target while keeping all actors below VFX.
		get_parent().move_child(self, -1)
	_pose_time = seconds
	_pose_elapsed = 0

func perform(pose: String, motion: String, contact_x: float = INF) -> void:
	if _poses.is_empty():
		if pose == "skill":
			super.play_buff()
		else:
			super.play_attack(facing_right)
		return
	_show_pose(pose, 0.29)
	if _active_tween:
		_active_tween.kill()
	# A new keyframe must start from the unit's calibrated proportions even if
	# the previous hit's rebound tween was stopped before restoring them.
	_anim_scale = Vector2.ONE
	_anim_rot = 0.0
	var distance: float = 48.0 if motion == "lunge" else -12.0 if motion == "recoil" else 0.0
	if not facing_right:
		distance = -distance
	_anim_offset = Vector2.ZERO
	_active_tween = create_tween()
	if weapon_style == "melee" and motion == "lunge" and is_finite(contact_x):
		var travel := maxf(0, contact_x - position.x - attack_anchor_local().x - 13.0)
		_pose_time = MELEE_ADVANCE + 0.08 + 0.22
		_active_tween.tween_property(self, "_anim_offset:x", travel, MELEE_ADVANCE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_active_tween.tween_interval(0.08)
		_active_tween.tween_property(self, "_anim_offset:x", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		return
	_active_tween.tween_property(self, "_anim_offset:x", distance, 0.055)
	_active_tween.tween_property(self, "_anim_offset:x", 0.0, 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func play_attack(right: bool = true) -> void:
	perform("attack_light", "recoil" if right and not _poses.is_empty() else "lunge")

func play_hit() -> void:
	_show_pose("hurt", 0.22)
	super()

func play_block() -> void:
	_show_pose("skill", 0.22)
	super()

func retire() -> void:
	_freeze_left = 0
	_show_pose("hurt", 0.52)
	play_death()
	if _flash_mat != null:
		_flash_mat.set_shader_parameter("death_gray", 1.0)
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.tween_callback(queue_free)
	else:
		queue_free()

func hitstop() -> void:
	_freeze_left = 0.08
	if _active_tween and _active_tween.is_valid():
		_active_tween.pause()

func _process(delta: float) -> void:
	if _freeze_left > 0:
		_freeze_left = maxf(0.0, _freeze_left - delta)
		if _freeze_left > 0:
			queue_redraw()
			return
		if _active_tween and _active_tween.is_valid():
			_active_tween.play()
	super(delta)
	_pose_elapsed += delta
	_pose_time -= delta
	if _pose_time <= 0 and _pose != "idle":
		_show_pose("idle", 0)

func _draw() -> void:
	if _poses.is_empty():
		super()
		return
	var frames: Array = _poses[_pose]
	var tex: Texture2D = frames[int(_pose_elapsed * float(_fps.get(_pose, 4.0))) % frames.size()]
	var w: float = _used.size.x * _sprite_scale() * 0.40
	if weapon_style == "melee":
		draw_set_transform(Vector2(_anim_offset.x, 0), 0, Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.7, -6), Vector2(w * 0.85, -5), Vector2(w, 2), Vector2(w * 0.58, 6), Vector2(-w * 0.9, 5)]), Color("#06080a"))
	var breath: float = 1.0 + 0.006 * sin(_time * 2.5) if _pose == "idle" else 1.0
	draw_set_transform(_anim_offset, _anim_rot, _anim_scale * Vector2(1, breath))
	draw_texture_rect(tex, Rect2(_draw_origin(), tex.get_size() * _sprite_scale()), false)
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	if _drone != null:
		var craft := _drone_rect()
		draw_texture_rect(_drone, craft, false)
		if _sensor != null:
			var unit := craft.size.x / 168.0
			draw_texture_rect(_sensor, Rect2(craft.position + Vector2(-32, 44) * unit, Vector2(24, 24) * unit), false)
