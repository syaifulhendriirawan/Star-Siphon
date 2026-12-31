class_name ComboPopEffect
extends Node2D
## Lightweight world-space floating badge for Ion Aurora shatter combos.
## Rendered inside SiphonRunArena/EffectsLayer so SiphonRunHud label count stays intact.

@export var duration: float = 0.55

var _label_text: String = "x2"
var _elapsed: float = 0.0
var _paused: bool = false


func configure(combo_count: int) -> void:
	_label_text = "x%d" % maxi(2, combo_count)
	_elapsed = 0.0
	queue_redraw()


func set_paused(paused: bool) -> void:
	_paused = paused


func _process(delta: float) -> void:
	if _paused:
		return
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)
	var alpha: float = 1.0 - t
	var rise_y: float = -lerpf(8.0, 34.0, 1.0 - pow(1.0 - t, 2.0))
	var ring_radius: float = lerpf(10.0, 36.0, t)
	var ring_color := Color(0.88, 0.30, 0.96, alpha * 0.72)
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 24, ring_color, 2.5, true)
	var font: Font = ThemeDB.fallback_font
	if font != null:
		draw_string(
			font,
			Vector2(-12.0, rise_y),
			_label_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			-1.0,
			18,
			Color(0.45, 0.98, 1.0, alpha)
		)
