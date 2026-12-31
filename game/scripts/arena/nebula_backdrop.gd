class_name NebulaBackdrop
extends Node2D
## Procedural Layered 2.5D placeholder nebula backdrop with two-depth starfield
## parallax so 16:9, ultrawide, and 1:1 viewports fill seamlessly without black bars.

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
