class_name NebulaBackdrop
extends Node2D
## Procedural Layered 2.5D placeholder nebula backdrop with two-depth starfield
## parallax so 16:9, ultrawide, and 1:1 viewports fill seamlessly without black bars.

# Align depletion tint/dimming with shaders/nebula_depletion.gdshader.
const DEPLETED_ASH_COLOR: Color = Color(0.035, 0.04, 0.065, 1.0)
const DEPLETED_CLOUD_DIM: float = 0.24
const DEPLETED_CLOUD_BLEND: float = 0.68
const DEPLETED_STAR_DIM: float = 0.26 / 0.55


class NebulaCloudSpec:
	var pos: Vector2
	var radius_x: float
	var radius_y: float
	var color: Color

	func _init(p_pos: Vector2, p_rx: float, p_ry: float, p_color: Color) -> void:
		pos = p_pos
		radius_x = p_rx
		radius_y = p_ry
		color = p_color


@onready var _backdrop_far: Node2D = $BackdropFar
@onready var _backdrop_mid: Node2D = $BackdropMid

var _built: bool = false
var _depletion: float = 0.0
var _clouds: Array[Polygon2D] = []
var _cloud_base_colors: Array[Color] = []
var _stars: Array[Polygon2D] = []
var _star_base_colors: Array[Color] = []


func build(seed_value: int) -> void:
	if _built or _backdrop_far == null or _backdrop_mid == null:
		return
	_built = true

	var deep_space := Polygon2D.new()
	deep_space.name = "DeepSpaceFill"
	deep_space.color = Color(0.03, 0.04, 0.08, 1.0)
	deep_space.polygon = PackedVector2Array([
		Vector2(-1800.0, -1800.0),
		Vector2(1800.0, -1800.0),
		Vector2(1800.0, 1800.0),
		Vector2(-1800.0, 1800.0),
	])
	_backdrop_far.add_child(deep_space)

	var nebula_specs: Array[NebulaCloudSpec] = [
		NebulaCloudSpec.new(Vector2(-280.0, -120.0), 520.0, 310.0, Color(0.11, 0.14, 0.30, 0.36)),
		NebulaCloudSpec.new(Vector2(310.0, 110.0), 480.0, 290.0, Color(0.07, 0.22, 0.32, 0.32)),
		NebulaCloudSpec.new(Vector2(40.0, -40.0), 340.0, 210.0, Color(0.18, 0.10, 0.28, 0.24)),
	]
	for i: int in range(nebula_specs.size()):
		var spec: NebulaCloudSpec = nebula_specs[i]
		var cloud := Polygon2D.new()
		cloud.name = "NebulaCloud_%d" % i
		cloud.position = spec.pos
		cloud.color = spec.color
		cloud.polygon = _make_ellipse_polygon(spec.radius_x, spec.radius_y, 18)
		_backdrop_far.add_child(cloud)
		_clouds.append(cloud)
		_cloud_base_colors.append(spec.color)

	var star_rng := RandomNumberGenerator.new()
	star_rng.seed = seed_value + 101
	for i: int in range(54):
		var is_mid: bool = (i % 3 == 0)
		var star := Polygon2D.new()
		star.name = "Star_%d" % i
		star.position = Vector2(
			star_rng.randf_range(-1100.0, 1100.0),
			star_rng.randf_range(-900.0, 900.0)
		)
		var radius: float = star_rng.randf_range(1.8, 3.2) if is_mid else star_rng.randf_range(1.0, 1.9)
		var alpha: float = star_rng.randf_range(0.45, 0.85) if is_mid else star_rng.randf_range(0.20, 0.48)
		star.color = Color(0.78, 0.90, 1.0, alpha)
		star.polygon = PackedVector2Array([
			Vector2(0.0, -radius),
			Vector2(radius, 0.0),
			Vector2(0.0, radius),
			Vector2(-radius, 0.0),
		])
		if is_mid:
			_backdrop_mid.add_child(star)
		else:
			_backdrop_far.add_child(star)
		_stars.append(star)
		_star_base_colors.append(star.color)
	_apply_depletion()


func set_depletion(ratio: float) -> void:
	_depletion = clampf(ratio, 0.0, 1.0)
	_apply_depletion()


func get_depletion() -> float:
	return _depletion


func _apply_depletion() -> void:
	var dim_cloud: float = lerpf(1.0, DEPLETED_CLOUD_DIM, _depletion)
	for i: int in range(_clouds.size()):
		var cloud: Polygon2D = _clouds[i]
		if not is_instance_valid(cloud):
			continue
		var base: Color = _cloud_base_colors[i]
		var tinted: Color = base.lerp(DEPLETED_ASH_COLOR, _depletion * DEPLETED_CLOUD_BLEND)
		tinted.a = base.a * dim_cloud
		cloud.color = tinted
	var dim_star: float = lerpf(1.0, DEPLETED_STAR_DIM, _depletion)
	for i: int in range(_stars.size()):
		var star: Polygon2D = _stars[i]
		if not is_instance_valid(star):
			continue
		var base: Color = _star_base_colors[i]
		star.color = Color(base.r, base.g, base.b, base.a * dim_star)


func update_parallax(rig_offset: Vector2) -> void:
	if _backdrop_far != null:
		_backdrop_far.position = -rig_offset * 0.03
	if _backdrop_mid != null:
		_backdrop_mid.position = -rig_offset * 0.08


func _make_ellipse_polygon(rx: float, ry: float, sides: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(sides):
		var angle: float = (TAU * float(i)) / float(sides)
		pts.append(Vector2(cos(angle) * rx, sin(angle) * ry))
	return pts
