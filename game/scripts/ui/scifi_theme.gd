class_name ScifiTheme
extends RefCounted
## Shared sci-fi UI Theme builder cached across SiphonRunHud and StationHub.

const SHIELD_WARNING_COLOR: Color = Color(1.0, 0.44, 0.34, 1.0)
const HEAT_READY_COLOR: Color = Color(1.0, 0.78, 0.32, 1.0)
const HEAT_OVERHEAT_COLOR: Color = Color(1.0, 0.40, 0.28, 1.0)
const NARROW_WIDTH_THRESHOLD: float = 780.0


class ThemeBundle:
	var theme: Theme
	var shield_warning_fill: StyleBoxFlat
	var heat_ready_fill: StyleBoxFlat
	var heat_overheat_fill: StyleBoxFlat

	func _init(
		p_theme: Theme,
		p_shield_warning_fill: StyleBoxFlat,
		p_heat_ready_fill: StyleBoxFlat,
		p_heat_overheat_fill: StyleBoxFlat
	) -> void:
		theme = p_theme
		shield_warning_fill = p_shield_warning_fill
		heat_ready_fill = p_heat_ready_fill
		heat_overheat_fill = p_heat_overheat_fill


static var _cached_bundle: ThemeBundle = null


static func build_hud_theme() -> ThemeBundle:
	if _cached_bundle != null:
		return _cached_bundle

	var theme := Theme.new()
	theme.default_font_size = 24
	theme.set_type_variation(&"HudCompactLabel", &"Label")
	theme.set_font_size("font_size", "HudCompactLabel", 20)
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

	var station_btn_normal := btn_normal.duplicate() as StyleBoxFlat
	station_btn_normal.content_margin_left = 8.0
	station_btn_normal.content_margin_right = 8.0
	station_btn_normal.content_margin_top = 6.0
	station_btn_normal.content_margin_bottom = 6.0
	var station_btn_hover := btn_hover.duplicate() as StyleBoxFlat
	station_btn_hover.content_margin_left = 8.0
	station_btn_hover.content_margin_right = 8.0
	station_btn_hover.content_margin_top = 6.0
	station_btn_hover.content_margin_bottom = 6.0
	var station_btn_pressed := btn_pressed.duplicate() as StyleBoxFlat
	station_btn_pressed.content_margin_left = 8.0
	station_btn_pressed.content_margin_right = 8.0
	station_btn_pressed.content_margin_top = 6.0
	station_btn_pressed.content_margin_bottom = 6.0
	var station_btn_disabled := btn_disabled.duplicate() as StyleBoxFlat
	station_btn_disabled.content_margin_left = 8.0
	station_btn_disabled.content_margin_right = 8.0
	station_btn_disabled.content_margin_top = 6.0
	station_btn_disabled.content_margin_bottom = 6.0
	theme.set_stylebox("normal", "StationCompactButton", station_btn_normal)
	theme.set_stylebox("hover", "StationCompactButton", station_btn_hover)
	theme.set_stylebox("focus", "StationCompactButton", station_btn_hover)
	theme.set_stylebox("pressed", "StationCompactButton", station_btn_pressed)
	theme.set_stylebox("disabled", "StationCompactButton", station_btn_disabled)

	theme.set_color("font_color", "Button", Color(0.94, 0.99, 1.0, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 1.0, 1.0, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.58, 0.66, 0.74, 0.85))
	theme.set_color("font_color", "Label", Color(0.92, 0.97, 1.0, 1.0))
	theme.set_color("font_color", "HudCompactLabel", Color(0.92, 0.97, 1.0, 1.0))

	_register_station_drawer_variations(theme, btn_disabled)

	_cached_bundle = ThemeBundle.new(
		theme,
		shield_warning_fill,
		heat_ready_fill,
		heat_overheat_fill
	)
	return _cached_bundle


static func _register_station_drawer_variations(theme: Theme, btn_disabled: StyleBoxFlat) -> void:
	const AETHER_TEXT: Color = Color(0.56, 0.94, 1.0, 1.0)
	const LEGACY_TEXT: Color = Color(1.0, 0.84, 0.44, 1.0)
	const MAX_TEXT: Color = Color(0.62, 0.72, 0.80, 0.90)
	const STAT_TEXT: Color = Color(0.66, 0.84, 0.92, 1.0)
	const KEEP_TEXT: Color = Color(0.72, 0.89, 0.97, 1.0)
	const LAST_CHANCE_TITLE: Color = Color(1.0, 0.80, 0.36, 1.0)
	const UNPAID_TITLE: Color = Color(1.0, 0.48, 0.38, 1.0)

	var upgrade_panel_bg := StyleBoxFlat.new()
	upgrade_panel_bg.bg_color = Color(0.04, 0.07, 0.13, 0.94)
	upgrade_panel_bg.border_color = Color(0.28, 0.78, 0.94, 0.78)
	upgrade_panel_bg.set_border_width_all(2)
	upgrade_panel_bg.set_corner_radius_all(8)
	upgrade_panel_bg.content_margin_left = 6.0
	upgrade_panel_bg.content_margin_right = 6.0
	upgrade_panel_bg.content_margin_top = 4.0
	upgrade_panel_bg.content_margin_bottom = 4.0
	theme.set_type_variation(&"UpgradePanel", &"PanelContainer")
	theme.set_stylebox("panel", "UpgradePanel", upgrade_panel_bg)

	var station_top_panel := StyleBoxFlat.new()
	station_top_panel.bg_color = Color(0.06, 0.09, 0.16, 0.88)
	station_top_panel.border_color = Color(0.28, 0.78, 0.94, 0.65)
	station_top_panel.set_border_width_all(2)
	station_top_panel.set_corner_radius_all(6)
	station_top_panel.content_margin_left = 8.0
	station_top_panel.content_margin_right = 8.0
	station_top_panel.content_margin_top = 4.0
	station_top_panel.content_margin_bottom = 4.0
	theme.set_type_variation(&"StationTopPanel", &"PanelContainer")
	theme.set_stylebox("panel", "StationTopPanel", station_top_panel)

	var row_box := StyleBoxFlat.new()
	row_box.bg_color = Color(0.08, 0.13, 0.22, 0.86)
	row_box.border_color = Color(0.20, 0.36, 0.50, 0.58)
	row_box.set_border_width_all(1)
	row_box.set_corner_radius_all(5)
	row_box.content_margin_left = 6.0
	row_box.content_margin_right = 6.0
	row_box.content_margin_top = 2.0
	row_box.content_margin_bottom = 2.0
	theme.set_type_variation(&"UpgradeRowPanel", &"PanelContainer")
	theme.set_stylebox("panel", "UpgradeRowPanel", row_box)

	var tab_idle := StyleBoxFlat.new()
	tab_idle.bg_color = Color(0.08, 0.14, 0.23, 0.90)
	tab_idle.border_color = Color(0.26, 0.44, 0.58, 0.65)
	tab_idle.set_border_width_all(1)
	tab_idle.set_corner_radius_all(4)
	tab_idle.content_margin_left = 4.0
	tab_idle.content_margin_right = 4.0
	tab_idle.content_margin_top = 2.0
	tab_idle.content_margin_bottom = 2.0

	var tab_idle_hover := tab_idle.duplicate() as StyleBoxFlat
	tab_idle_hover.bg_color = Color(0.11, 0.22, 0.34, 0.96)
	tab_idle_hover.border_color = Color(0.42, 0.78, 0.94, 0.85)

	var tab_active := tab_idle.duplicate() as StyleBoxFlat
	tab_active.bg_color = Color(0.14, 0.34, 0.50, 0.98)
	tab_active.border_color = Color(0.50, 0.94, 1.0, 0.95)
	tab_active.set_border_width_all(2)

	var tab_active_hover := tab_active.duplicate() as StyleBoxFlat
	tab_active_hover.bg_color = Color(0.18, 0.42, 0.60, 1.0)
	tab_active_hover.border_color = Color(0.72, 0.98, 1.0, 1.0)

	var compact_disabled := btn_disabled.duplicate() as StyleBoxFlat
	compact_disabled.content_margin_left = 4.0
	compact_disabled.content_margin_right = 4.0
	compact_disabled.content_margin_top = 2.0
	compact_disabled.content_margin_bottom = 2.0

	theme.set_type_variation(&"UpgradeTabButton", &"Button")
	theme.set_font_size("font_size", "UpgradeTabButton", 18)
	theme.set_stylebox("normal", "UpgradeTabButton", tab_idle)
	theme.set_stylebox("hover", "UpgradeTabButton", tab_idle_hover)
	theme.set_stylebox("focus", "UpgradeTabButton", tab_idle_hover)
	theme.set_stylebox("pressed", "UpgradeTabButton", tab_active)
	theme.set_stylebox("hover_pressed", "UpgradeTabButton", tab_active_hover)
	theme.set_stylebox("disabled", "UpgradeTabButton", compact_disabled)
	theme.set_color("font_color", "UpgradeTabButton", Color(0.78, 0.88, 0.95, 1.0))

	theme.set_type_variation(&"UpgradeTabActiveButton", &"Button")
	theme.set_font_size("font_size", "UpgradeTabActiveButton", 18)
	theme.set_stylebox("normal", "UpgradeTabActiveButton", tab_active)
	theme.set_stylebox("hover", "UpgradeTabActiveButton", tab_active_hover)
	theme.set_stylebox("focus", "UpgradeTabActiveButton", tab_active_hover)
	theme.set_stylebox("pressed", "UpgradeTabActiveButton", tab_active)
	theme.set_stylebox("hover_pressed", "UpgradeTabActiveButton", tab_active_hover)
	theme.set_stylebox("disabled", "UpgradeTabActiveButton", compact_disabled)
	theme.set_color("font_color", "UpgradeTabActiveButton", Color(0.98, 1.0, 1.0, 1.0))
	theme.set_color("font_pressed_color", "UpgradeTabActiveButton", Color(1.0, 1.0, 1.0, 1.0))
	theme.set_color("font_hover_pressed_color", "UpgradeTabActiveButton", Color(1.0, 1.0, 1.0, 1.0))

	var compact_btn_normal := tab_idle_hover.duplicate() as StyleBoxFlat
	compact_btn_normal.content_margin_left = 6.0
	compact_btn_normal.content_margin_right = 6.0
	compact_btn_normal.content_margin_top = 2.0
	compact_btn_normal.content_margin_bottom = 2.0
	var compact_btn_hover := tab_active_hover.duplicate() as StyleBoxFlat
	compact_btn_hover.content_margin_left = 6.0
	compact_btn_hover.content_margin_right = 6.0
	compact_btn_hover.content_margin_top = 2.0
	compact_btn_hover.content_margin_bottom = 2.0
	theme.set_type_variation(&"UpgradeCompactButton", &"Button")
	theme.set_font_size("font_size", "UpgradeCompactButton", 18)
	theme.set_stylebox("normal", "UpgradeCompactButton", compact_btn_normal)
	theme.set_stylebox("hover", "UpgradeCompactButton", compact_btn_hover)
	theme.set_stylebox("focus", "UpgradeCompactButton", compact_btn_hover)
	theme.set_stylebox("pressed", "UpgradeCompactButton", tab_active)
	theme.set_stylebox("disabled", "UpgradeCompactButton", compact_disabled)

	theme.set_type_variation(&"UpgradeHeaderAetherLabel", &"Label")
	theme.set_font_size("font_size", "UpgradeHeaderAetherLabel", 18)
	theme.set_color("font_color", "UpgradeHeaderAetherLabel", AETHER_TEXT)

	theme.set_type_variation(&"UpgradeHeaderLegacyLabel", &"Label")
	theme.set_font_size("font_size", "UpgradeHeaderLegacyLabel", 18)
	theme.set_color("font_color", "UpgradeHeaderLegacyLabel", LEGACY_TEXT)

	theme.set_type_variation(&"UpgradeNameLabel", &"Label")
	theme.set_font_size("font_size", "UpgradeNameLabel", 18)
	theme.set_color("font_color", "UpgradeNameLabel", Color(0.92, 0.97, 1.0, 1.0))

	theme.set_type_variation(&"UpgradeCostAetherLabel", &"Label")
	theme.set_font_size("font_size", "UpgradeCostAetherLabel", 18)
	theme.set_color("font_color", "UpgradeCostAetherLabel", AETHER_TEXT)

	theme.set_type_variation(&"UpgradeCostLegacyLabel", &"Label")
	theme.set_font_size("font_size", "UpgradeCostLegacyLabel", 18)
	theme.set_color("font_color", "UpgradeCostLegacyLabel", LEGACY_TEXT)

	theme.set_type_variation(&"UpgradeCostMaxLabel", &"Label")
	theme.set_font_size("font_size", "UpgradeCostMaxLabel", 18)
	theme.set_color("font_color", "UpgradeCostMaxLabel", MAX_TEXT)

	theme.set_type_variation(&"UpgradeStatLabel", &"Label")
	theme.set_font_size("font_size", "UpgradeStatLabel", 18)
	theme.set_color("font_color", "UpgradeStatLabel", STAT_TEXT)

	var blackout_card := StyleBoxFlat.new()
	blackout_card.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	blackout_card.border_color = Color(1.0, 0.56, 0.36, 0.85)
	blackout_card.set_border_width_all(2)
	blackout_card.set_corner_radius_all(8)
	blackout_card.content_margin_left = 14.0
	blackout_card.content_margin_right = 14.0
	blackout_card.content_margin_top = 10.0
	blackout_card.content_margin_bottom = 10.0
	theme.set_type_variation(&"BlackoutCardPanel", &"PanelContainer")
	theme.set_stylebox("panel", "BlackoutCardPanel", blackout_card)

	theme.set_type_variation(&"BlackoutTitleLastChanceLabel", &"Label")
	theme.set_font_size("font_size", "BlackoutTitleLastChanceLabel", 20)
	theme.set_color("font_color", "BlackoutTitleLastChanceLabel", LAST_CHANCE_TITLE)

	theme.set_type_variation(&"BlackoutTitleUnpaidLabel", &"Label")
	theme.set_font_size("font_size", "BlackoutTitleUnpaidLabel", 20)
	theme.set_color("font_color", "BlackoutTitleUnpaidLabel", UNPAID_TITLE)

	theme.set_type_variation(&"BlackoutSummaryLabel", &"Label")
	theme.set_font_size("font_size", "BlackoutSummaryLabel", 18)
	theme.set_color("font_color", "BlackoutSummaryLabel", Color(0.92, 0.97, 1.0, 1.0))

	theme.set_type_variation(&"BlackoutKeepLabel", &"Label")
	theme.set_font_size("font_size", "BlackoutKeepLabel", 18)
	theme.set_color("font_color", "BlackoutKeepLabel", KEEP_TEXT)

	var blackout_btn_normal := compact_btn_normal.duplicate() as StyleBoxFlat
	blackout_btn_normal.content_margin_left = 10.0
	blackout_btn_normal.content_margin_right = 10.0
	blackout_btn_normal.content_margin_top = 6.0
	blackout_btn_normal.content_margin_bottom = 6.0
	var blackout_btn_hover := compact_btn_hover.duplicate() as StyleBoxFlat
	blackout_btn_hover.content_margin_left = 10.0
	blackout_btn_hover.content_margin_right = 10.0
	blackout_btn_hover.content_margin_top = 6.0
	blackout_btn_hover.content_margin_bottom = 6.0
	theme.set_type_variation(&"BlackoutActionButton", &"Button")
	theme.set_font_size("font_size", "BlackoutActionButton", 18)
	theme.set_stylebox("normal", "BlackoutActionButton", blackout_btn_normal)
	theme.set_stylebox("hover", "BlackoutActionButton", blackout_btn_hover)
	theme.set_stylebox("focus", "BlackoutActionButton", blackout_btn_hover)
	theme.set_stylebox("pressed", "BlackoutActionButton", tab_active)
	theme.set_stylebox("disabled", "BlackoutActionButton", compact_disabled)

	# --- Mutation Perk Draft overlay variations (all fonts >= 18px) ---
	var draft_backdrop := StyleBoxFlat.new()
	draft_backdrop.bg_color = Color(0.03, 0.05, 0.11, 0.88)
	draft_backdrop.border_color = Color(0.28, 0.82, 0.96, 0.65)
	draft_backdrop.set_border_width_all(1)
	draft_backdrop.set_corner_radius_all(8)
	draft_backdrop.content_margin_left = 10.0
	draft_backdrop.content_margin_right = 10.0
	draft_backdrop.content_margin_top = 8.0
	draft_backdrop.content_margin_bottom = 8.0
	theme.set_type_variation(&"PerkDraftBackdropPanel", &"PanelContainer")
	theme.set_stylebox("panel", "PerkDraftBackdropPanel", draft_backdrop)

	var perk_card := StyleBoxFlat.new()
	perk_card.bg_color = Color(0.06, 0.10, 0.19, 0.96)
	perk_card.border_color = Color(0.32, 0.80, 0.98, 0.80)
	perk_card.set_border_width_all(2)
	perk_card.set_corner_radius_all(7)
	perk_card.content_margin_left = 10.0
	perk_card.content_margin_right = 10.0
	perk_card.content_margin_top = 8.0
	perk_card.content_margin_bottom = 8.0
	theme.set_type_variation(&"PerkCardPanel", &"PanelContainer")
	theme.set_stylebox("panel", "PerkCardPanel", perk_card)

	var perk_card_biome := perk_card.duplicate() as StyleBoxFlat
	perk_card_biome.bg_color = Color(0.05, 0.13, 0.19, 0.97)
	perk_card_biome.border_color = Color(0.22, 0.96, 0.72, 0.92)
	theme.set_type_variation(&"PerkCardBiomePanel", &"PanelContainer")
	theme.set_stylebox("panel", "PerkCardBiomePanel", perk_card_biome)

	theme.set_type_variation(&"PerkHeaderLabel", &"Label")
	theme.set_font_size("font_size", "PerkHeaderLabel", 20)
	theme.set_color("font_color", "PerkHeaderLabel", Color(0.76, 0.96, 1.0, 1.0))

	theme.set_type_variation(&"PerkTitleLabel", &"Label")
	theme.set_font_size("font_size", "PerkTitleLabel", 20)
	theme.set_color("font_color", "PerkTitleLabel", Color(0.95, 0.99, 1.0, 1.0))

	theme.set_type_variation(&"PerkTagBiomeLabel", &"Label")
	theme.set_font_size("font_size", "PerkTagBiomeLabel", 18)
	theme.set_color("font_color", "PerkTagBiomeLabel", Color(0.28, 0.98, 0.74, 1.0))

	theme.set_type_variation(&"PerkTagTacticalLabel", &"Label")
	theme.set_font_size("font_size", "PerkTagTacticalLabel", 18)
	theme.set_color("font_color", "PerkTagTacticalLabel", Color(1.0, 0.82, 0.42, 1.0))

	theme.set_type_variation(&"PerkDescLabel", &"Label")
	theme.set_font_size("font_size", "PerkDescLabel", 18)
	theme.set_color("font_color", "PerkDescLabel", Color(0.78, 0.90, 0.97, 1.0))

	theme.set_type_variation(&"PerkStackLabel", &"Label")
	theme.set_font_size("font_size", "PerkStackLabel", 18)
	theme.set_color("font_color", "PerkStackLabel", AETHER_TEXT)

	var perk_btn_normal := blackout_btn_normal.duplicate() as StyleBoxFlat
	perk_btn_normal.border_color = Color(0.36, 0.92, 1.0, 0.90)
	var perk_btn_hover := blackout_btn_hover.duplicate() as StyleBoxFlat
	perk_btn_hover.border_color = Color(0.70, 0.99, 1.0, 1.0)
	theme.set_type_variation(&"PerkSelectButton", &"Button")
	theme.set_font_size("font_size", "PerkSelectButton", 18)
	theme.set_stylebox("normal", "PerkSelectButton", perk_btn_normal)
	theme.set_stylebox("hover", "PerkSelectButton", perk_btn_hover)
	theme.set_stylebox("focus", "PerkSelectButton", perk_btn_hover)
	theme.set_stylebox("pressed", "PerkSelectButton", tab_active)
	theme.set_stylebox("disabled", "PerkSelectButton", compact_disabled)

	# --- Dr. Nara Narrative Toast variations (all fonts >= 18px) ---
	var toast_panel := StyleBoxFlat.new()
	toast_panel.bg_color = Color(0.04, 0.08, 0.16, 0.90)
	toast_panel.border_color = Color(0.30, 0.90, 0.98, 0.85)
	toast_panel.set_border_width_all(2)
	toast_panel.set_corner_radius_all(7)
	toast_panel.content_margin_left = 10.0
	toast_panel.content_margin_right = 10.0
	toast_panel.content_margin_top = 8.0
	toast_panel.content_margin_bottom = 8.0
	theme.set_type_variation(&"NarrativeToastPanel", &"PanelContainer")
	theme.set_stylebox("panel", "NarrativeToastPanel", toast_panel)

	theme.set_type_variation(&"NarrativeSpeakerLabel", &"Label")
	theme.set_font_size("font_size", "NarrativeSpeakerLabel", 18)
	theme.set_color("font_color", "NarrativeSpeakerLabel", Color(0.34, 0.96, 0.92, 1.0))

	theme.set_type_variation(&"NarrativeLineLabel", &"Label")
	theme.set_font_size("font_size", "NarrativeLineLabel", 18)
	theme.set_color("font_color", "NarrativeLineLabel", Color(0.92, 0.98, 1.0, 1.0))

	# --- Act 1 Complete overlay variations (all fonts >= 18px) ---
	var act1_card := StyleBoxFlat.new()
	act1_card.bg_color = Color(0.04, 0.08, 0.16, 0.95)
	act1_card.border_color = Color(0.28, 0.96, 0.78, 0.90)
	act1_card.set_border_width_all(2)
	act1_card.set_corner_radius_all(8)
	act1_card.content_margin_left = 14.0
	act1_card.content_margin_right = 14.0
	act1_card.content_margin_top = 10.0
	act1_card.content_margin_bottom = 10.0
	theme.set_type_variation(&"Act1CardPanel", &"PanelContainer")
	theme.set_stylebox("panel", "Act1CardPanel", act1_card)

	var act1_narration := StyleBoxFlat.new()
	act1_narration.bg_color = Color(0.06, 0.12, 0.22, 0.90)
	act1_narration.border_color = Color(0.28, 0.80, 0.94, 0.65)
	act1_narration.set_border_width_all(1)
	act1_narration.set_corner_radius_all(6)
	act1_narration.content_margin_left = 8.0
	act1_narration.content_margin_right = 8.0
	act1_narration.content_margin_top = 6.0
	act1_narration.content_margin_bottom = 6.0
	theme.set_type_variation(&"Act1NarrationPanel", &"PanelContainer")
	theme.set_stylebox("panel", "Act1NarrationPanel", act1_narration)

	theme.set_type_variation(&"Act1TitleLabel", &"Label")
	theme.set_font_size("font_size", "Act1TitleLabel", 22)
	theme.set_color("font_color", "Act1TitleLabel", Color(0.36, 0.98, 0.82, 1.0))

	theme.set_type_variation(&"Act1StatLabel", &"Label")
	theme.set_font_size("font_size", "Act1StatLabel", 18)
	theme.set_color("font_color", "Act1StatLabel", Color(0.92, 0.98, 1.0, 1.0))

	var act1_btn_normal := blackout_btn_normal.duplicate() as StyleBoxFlat
	act1_btn_normal.border_color = Color(0.34, 0.94, 0.84, 0.90)
	var act1_btn_hover := blackout_btn_hover.duplicate() as StyleBoxFlat
	act1_btn_hover.border_color = Color(0.72, 1.0, 0.94, 1.0)
	theme.set_type_variation(&"Act1ActionButton", &"Button")
	theme.set_font_size("font_size", "Act1ActionButton", 18)
	theme.set_stylebox("normal", "Act1ActionButton", act1_btn_normal)
	theme.set_stylebox("hover", "Act1ActionButton", act1_btn_hover)
	theme.set_stylebox("focus", "Act1ActionButton", act1_btn_hover)
	theme.set_stylebox("pressed", "Act1ActionButton", tab_active)
	theme.set_stylebox("disabled", "Act1ActionButton", compact_disabled)

	# --- Accessibility Settings Overlay variations (Layer 11, all fonts >= 18px) ---
	var settings_card := StyleBoxFlat.new()
	settings_card.bg_color = Color(0.04, 0.08, 0.16, 0.97)
	settings_card.border_color = Color(0.34, 0.88, 1.0, 0.90)
	settings_card.set_border_width_all(2)
	settings_card.set_corner_radius_all(8)
	settings_card.content_margin_left = 16.0
	settings_card.content_margin_right = 16.0
	settings_card.content_margin_top = 12.0
	settings_card.content_margin_bottom = 12.0
	theme.set_type_variation(&"SettingsCardPanel", &"PanelContainer")
	theme.set_stylebox("panel", "SettingsCardPanel", settings_card)

	theme.set_type_variation(&"SettingsTitleLabel", &"Label")
	theme.set_font_size("font_size", "SettingsTitleLabel", 22)
	theme.set_color("font_color", "SettingsTitleLabel", Color(0.84, 0.98, 1.0, 1.0))

	theme.set_type_variation(&"SettingsRowLabel", &"Label")
	theme.set_font_size("font_size", "SettingsRowLabel", 18)
	theme.set_color("font_color", "SettingsRowLabel", Color(0.88, 0.95, 1.0, 1.0))

	theme.set_type_variation(&"SettingsValueLabel", &"Label")
	theme.set_font_size("font_size", "SettingsValueLabel", 18)
	theme.set_color("font_color", "SettingsValueLabel", AETHER_TEXT)

	var settings_btn_normal := blackout_btn_normal.duplicate() as StyleBoxFlat
	settings_btn_normal.border_color = Color(0.35, 0.86, 1.0, 0.85)
	settings_btn_normal.content_margin_left = 10.0
	settings_btn_normal.content_margin_right = 10.0
	settings_btn_normal.content_margin_top = 4.0
	settings_btn_normal.content_margin_bottom = 4.0
	var settings_btn_hover := blackout_btn_hover.duplicate() as StyleBoxFlat
	settings_btn_hover.border_color = Color(0.72, 0.99, 1.0, 1.0)
	settings_btn_hover.content_margin_left = 10.0
	settings_btn_hover.content_margin_right = 10.0
	settings_btn_hover.content_margin_top = 4.0
	settings_btn_hover.content_margin_bottom = 4.0
	theme.set_type_variation(&"SettingsActionButton", &"Button")
	theme.set_font_size("font_size", "SettingsActionButton", 18)
	theme.set_stylebox("normal", "SettingsActionButton", settings_btn_normal)
	theme.set_stylebox("hover", "SettingsActionButton", settings_btn_hover)
	theme.set_stylebox("focus", "SettingsActionButton", settings_btn_hover)
	theme.set_stylebox("pressed", "SettingsActionButton", tab_active)
	theme.set_stylebox("disabled", "SettingsActionButton", compact_disabled)

	theme.set_type_variation(&"SettingsCloseButton", &"Button")
	theme.set_font_size("font_size", "SettingsCloseButton", 18)
	theme.set_stylebox("normal", "SettingsCloseButton", settings_btn_normal)
	theme.set_stylebox("hover", "SettingsCloseButton", settings_btn_hover)
	theme.set_stylebox("focus", "SettingsCloseButton", settings_btn_hover)
	theme.set_stylebox("pressed", "SettingsCloseButton", tab_active)
	theme.set_stylebox("disabled", "SettingsCloseButton", compact_disabled)

	var slider_track := StyleBoxFlat.new()
	slider_track.bg_color = Color(0.08, 0.14, 0.24, 0.96)
	slider_track.border_color = Color(0.24, 0.44, 0.60, 0.72)
	slider_track.set_border_width_all(1)
	slider_track.set_corner_radius_all(4)
	slider_track.content_margin_top = 4.0
	slider_track.content_margin_bottom = 4.0
	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = Color(0.28, 0.86, 1.0, 0.95)
	slider_fill.set_corner_radius_all(4)
	var slider_fill_hi := slider_fill.duplicate() as StyleBoxFlat
	slider_fill_hi.bg_color = Color(0.56, 0.96, 1.0, 1.0)
	theme.set_stylebox("slider", "HSlider", slider_track)
	theme.set_stylebox("grabber_area", "HSlider", slider_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", slider_fill_hi)
