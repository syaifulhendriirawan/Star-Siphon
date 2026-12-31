class_name DrNaraPortrait
extends Control
## Lightweight shared geometric placeholder portrait for Dr. Nara.
## Reused in both NarrativeToast and Act1CompleteOverlay so there is a single
## visual source of truth (Issue #9 can swap in the refined AI portrait here).

const BG_COLOR: Color = Color(0.05, 0.11, 0.19, 1.0)
const FRAME_COLOR: Color = Color(0.32, 0.88, 1.0, 0.90)
const SUIT_COLOR: Color = Color(0.14, 0.28, 0.42, 1.0)
const SKIN_SILHOUETTE_COLOR: Color = Color(0.09, 0.17, 0.27, 1.0)
const VISOR_COLOR: Color = Color(0.36, 0.95, 0.98, 0.95)
const VISOR_HIGHLIGHT_COLOR: Color = Color(0.84, 1.0, 1.0, 0.85)
const ACCENT_COLOR: Color = Color(0.24, 0.94, 0.72, 0.90)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(56.0, 56.0)
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	var w: float = maxf(1.0, size.x)
	var h: float = maxf(1.0, size.y)
	var rect := Rect2(Vector2.ZERO, Vector2(w, h))
	draw_rect(rect, BG_COLOR, true)

	# Shoulder silhouette
	var shoulders := PackedVector2Array([
		Vector2(w * 0.12, h * 0.98),
		Vector2(w * 0.24, h * 0.68),
		Vector2(w * 0.50, h * 0.64),
		Vector2(w * 0.76, h * 0.68),
		Vector2(w * 0.88, h * 0.98),
	])
	draw_colored_polygon(shoulders, SUIT_COLOR)

	# Collar accent strip
	draw_line(
		Vector2(w * 0.30, h * 0.72),
		Vector2(w * 0.50, h * 0.80),
		ACCENT_COLOR,
		maxf(1.5, w * 0.035)
	)
	draw_line(
		Vector2(w * 0.50, h * 0.80),
		Vector2(w * 0.70, h * 0.72),
		ACCENT_COLOR,
		maxf(1.5, w * 0.035)
	)

	# Helmet dome
	var head_center := Vector2(w * 0.50, h * 0.40)
	var head_r: float = minf(w, h) * 0.25
	draw_circle(head_center, head_r, SUIT_COLOR)
	draw_circle(head_center, head_r * 0.86, SKIN_SILHOUETTE_COLOR)

	# Glowing science visor + subtle specular glint
	var visor_rect := Rect2(
		head_center + Vector2(-head_r * 0.68, -head_r * 0.24),
		Vector2(head_r * 1.36, head_r * 0.44)
	)
	draw_rect(visor_rect, VISOR_COLOR, true)
	draw_rect(
		Rect2(visor_rect.position + Vector2(visor_rect.size.x * 0.12, visor_rect.size.y * 0.18), Vector2(visor_rect.size.x * 0.36, visor_rect.size.y * 0.24)),
		VISOR_HIGHLIGHT_COLOR,
		true
	)

	# Outer geometric border
	draw_rect(rect.grow(-1.0), FRAME_COLOR, false, maxf(1.5, minf(w, h) * 0.035))
