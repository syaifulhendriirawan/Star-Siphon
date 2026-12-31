class_name ScifiTheme
extends RefCounted
## Shared sci-fi UI Theme builder used across SiphonRunHud and StationHub.

const SHIELD_WARNING_COLOR: Color = Color(1.0, 0.44, 0.34, 1.0)
const HEAT_READY_COLOR: Color = Color(1.0, 0.78, 0.32, 1.0)
const HEAT_OVERHEAT_COLOR: Color = Color(1.0, 0.40, 0.28, 1.0)
const AETHER_ACCENT_COLOR: Color = Color(0.45, 0.94, 1.0, 1.0)
const BIO_ACCENT_COLOR: Color = Color(0.36, 0.96, 0.72, 1.0)


static func build_hud_theme() -> Dictionary:
	var theme := Theme.new()
	theme.default_font_size = 24
	theme.set_type_variation(&"HudCompactLabel", &"Label")
	theme.set_font_size("font_size", "HudCompactLabel", 20)
	theme.set_type_variation(&"StationTitleLabel", &"Label")
	theme.set_font_size("font_size", "StationTitleLabel", 26)
	theme.set_type_variation(&"StationCompactButton", &"Button")
	theme.set_font_size("font_size", "StationCompactButton", 20)

	var panel_box := StyleBoxFlat.new()
	panel_box.bg_color = Color(0.06, 0.09, 0.16, 0.88)
	panel_box.border_color = Color(0.28, 0.78, 0.94, 0.65)
	panel_box.set_border_width_all(2)
	panel_box.set_corner_radius_all(6)
	panel_box.content_margin_left = 12.0
	panel_box.content_margin_right = 12.0
	panel_box.content_margin_top = 6.0
	panel_box.content_margin_bottom = 6.0
	theme.set_stylebox("panel", "PanelContainer", panel_box)

	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	bar_bg.border_color = Color(0.24, 0.44, 0.58, 0.70)
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(4)

	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.28, 0.86, 1.0, 0.95)
	bar_fill.set_corner_radius_all(3)

	var shield_warning_fill := bar_fill.duplicate() as StyleBoxFlat
	shield_warning_fill.bg_color = SHIELD_WARNING_COLOR

	var heat_ready_fill := bar_fill.duplicate() as StyleBoxFlat
	heat_ready_fill.bg_color = HEAT_READY_COLOR

	var heat_overheat_fill := bar_fill.duplicate() as StyleBoxFlat
	heat_overheat_fill.bg_color = HEAT_OVERHEAT_COLOR

	theme.set_stylebox("background", "ProgressBar", bar_bg)
	theme.set_stylebox("fill", "ProgressBar", bar_fill)

	var btn_normal := StyleBoxFlat.new()
	btn_normal.bg_color = Color(0.10, 0.22, 0.34, 0.92)
	btn_normal.border_color = Color(0.35, 0.88, 1.0, 0.85)
	btn_normal.set_border_width_all(2)
	btn_normal.set_corner_radius_all(6)
	btn_normal.content_margin_left = 12.0
	btn_normal.content_margin_right = 12.0
	btn_normal.content_margin_top = 8.0
	btn_normal.content_margin_bottom = 8.0

	var btn_hover := btn_normal.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color(0.15, 0.34, 0.50, 0.98)
	btn_hover.border_color = Color(0.60, 0.96, 1.0, 1.0)

	var btn_pressed := btn_normal.duplicate() as StyleBoxFlat
	btn_pressed.bg_color = Color(0.07, 0.16, 0.26, 0.98)

	var btn_disabled := btn_normal.duplicate() as StyleBoxFlat
	btn_disabled.bg_color = Color(0.08, 0.10, 0.15, 0.65)
	btn_disabled.border_color = Color(0.30, 0.38, 0.48, 0.45)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)
	theme.set_stylebox("normal", "StationCompactButton", btn_normal)
	theme.set_stylebox("hover", "StationCompactButton", btn_hover)
	theme.set_stylebox("focus", "StationCompactButton", btn_hover)
	theme.set_stylebox("pressed", "StationCompactButton", btn_pressed)
	theme.set_stylebox("disabled", "StationCompactButton", btn_disabled)

	theme.set_color("font_color", "Button", Color(0.94, 0.99, 1.0, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 1.0, 1.0, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.58, 0.66, 0.74, 0.85))
	theme.set_color("font_color", "StationCompactButton", Color(0.94, 0.99, 1.0, 1.0))
	theme.set_color("font_hover_color", "StationCompactButton", Color(1.0, 1.0, 1.0, 1.0))
	theme.set_color("font_disabled_color", "StationCompactButton", Color(0.58, 0.66, 0.74, 0.85))
	theme.set_color("font_color", "Label", Color(0.92, 0.97, 1.0, 1.0))
	theme.set_color("font_color", "HudCompactLabel", Color(0.92, 0.97, 1.0, 1.0))

	return {
		"theme": theme,
		"shield_warning_fill": shield_warning_fill,
		"heat_ready_fill": heat_ready_fill,
		"heat_overheat_fill": heat_overheat_fill,
	}
