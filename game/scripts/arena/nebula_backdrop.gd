class_name NebulaBackdrop
extends Node2D
## Layered 2.5D dithered nebula backdrop using seamless nebula_far.png and
## nebula_mid.png textures with two-depth parallax so 16:9, ultrawide, and 1:1
## viewports fill seamlessly without black bars or WebGL2 color banding.

# Align depletion tint/dimming with shaders/nebula_depletion.gdshader.
const DEPLETED_ASH_COLOR: Color = Color(0.035, 0.04, 0.065, 1.0)
const DEPLETED_CLOUD_DIM: float = 0.24
const DEPLETED_CLOUD_BLEND: float = 0.68
const NEBULA_FAR_TEX: Texture2D = preload("res://assets/textures/nebula/nebula_far.png")
const NEBULA_MID_TEX: Texture2D = preload("res://assets/textures/nebula/nebula_mid.png")

@onready var _backdrop_far: Node2D = $BackdropFar
@onready var _backdrop_mid: Node2D = $BackdropMid

var _built: bool = false
var _depletion: float = 0.0
var _far_sprite: Sprite2D = null
var _mid_sprite: Sprite2D = null


func build(_seed_value: int) -> void:
	if _built or _backdrop_far == null or _backdrop_mid == null:
		return
	_built = true

	var deep_space := Polygon2D.new()
	deep_space.name = "DeepSpaceFill"
	deep_space.color = DEPLETED_ASH_COLOR
	deep_space.polygon = PackedVector2Array([
		Vector2(-1800.0, -1800.0),
		Vector2(1800.0, -1800.0),
		Vector2(1800.0, 1800.0),
		Vector2(-1800.0, 1800.0),
	])
	_backdrop_far.add_child(deep_space)

	_far_sprite = Sprite2D.new()
	_far_sprite.name = "NebulaFarLayer"
	_far_sprite.texture = NEBULA_FAR_TEX
	_far_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_far_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_far_sprite.region_enabled = true
	_far_sprite.region_rect = Rect2(-900.0, -900.0, 1800.0, 1800.0)
	_far_sprite.scale = Vector2(2.0, 2.0)
	_backdrop_far.add_child(_far_sprite)

	_mid_sprite = Sprite2D.new()
	_mid_sprite.name = "NebulaMidLayer"
	_mid_sprite.texture = NEBULA_MID_TEX
	_mid_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_mid_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mid_sprite.region_enabled = true
	_mid_sprite.region_rect = Rect2(-900.0, -900.0, 1800.0, 1800.0)
	_mid_sprite.scale = Vector2(2.0, 2.0)
	_backdrop_mid.add_child(_mid_sprite)

	_apply_depletion()


func set_depletion(ratio: float) -> void:
	_depletion = clampf(ratio, 0.0, 1.0)
	_apply_depletion()


func get_depletion() -> float:
	return _depletion


func _apply_depletion() -> void:
	var dim_factor: float = lerpf(1.0, DEPLETED_CLOUD_DIM, _depletion)
	var far_tint: Color = Color.WHITE.lerp(
		Color(0.55, 0.60, 0.72, 1.0),
		_depletion * DEPLETED_CLOUD_BLEND
	)
	if is_instance_valid(_far_sprite):
		_far_sprite.modulate = Color(
			far_tint.r * lerpf(1.0, 0.36, _depletion),
			far_tint.g * lerpf(1.0, 0.38, _depletion),
			far_tint.b * lerpf(1.0, 0.44, _depletion),
			1.0
		)
	if is_instance_valid(_mid_sprite):
		_mid_sprite.modulate = Color(1.0, 1.0, 1.0, dim_factor)


func update_parallax(rig_offset: Vector2) -> void:
	if _backdrop_far != null:
		_backdrop_far.position = -rig_offset * 0.03
	if _backdrop_mid != null:
		_backdrop_mid.position = -rig_offset * 0.08
