class_name ComboPopEffect
extends TimedArenaEffect
## Lightweight world-space floating badge for Ion Aurora shatter combos.
## Rendered inside SiphonRunArena/EffectsLayer so SiphonRunHud label count stays intact.

var _label_text: String = "x2"


func _init() -> void:
	duration = 0.55


func configure(combo_count: int) -> void:
	_label_text = "x%d" % maxi(2, combo_count)
	_reset_timer()


func _draw() -> void:
	var t: float = _get_progress()
	var alpha: float = 1.0 - t
	var rise_y: float = -lerpf(8.0, 34.0, 1.0 - pow(1.0 - t, 2.0))
	var ring_radius: float = lerpf(10.0, 36.0, t)
	var ring_color := Color(0.88, 0.30, 0.96, alpha * 0.72)
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 24, ring_color, 2.5, true)
	var font: Font = ThemeDB.fallback_font
	if font != null:
		draw_string(
			font,
			Vector2(-48.0, rise_y),
			_label_text,
			HORIZONTAL_ALIGNMENT_CENTER,
			96.0,
			18,
			Color(0.45, 0.98, 1.0, alpha)
		)
