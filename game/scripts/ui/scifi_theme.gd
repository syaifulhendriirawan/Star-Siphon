class_name ScifiTheme
extends RefCounted
## Shared custom sci-fi UI Theme builder backed by 9-slice StyleBoxTexture frames
## from ui_atlas.png (cached once across SiphonRunHud, StationHub, and overlays).

const SHIELD_WARNING_COLOR: Color = Color(1.0, 0.44, 0.34, 1.0)
const HEAT_READY_COLOR: Color = Color(1.0, 0.78, 0.32, 1.0)
const HEAT_OVERHEAT_COLOR: Color = Color(1.0, 0.40, 0.28, 1.0)
const NARROW_WIDTH_THRESHOLD: float = 780.0


class ThemeBundle:
	var theme: Theme
	var shield_warning_fill: StyleBox
	var heat_ready_fill: StyleBox
	var heat_overheat_fill: StyleBox

	func _init(
		p_theme: Theme,
		p_shield_warning_fill: StyleBox,
		p_heat_ready_fill: StyleBox,
		p_heat_overheat_fill: StyleBox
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

	var panel_box: StyleBoxTexture = AssetAtlas.make_nine_slice("panel_main_9s", 12.0, 8.0, 12.0, 8.0)
	theme.set_stylebox("panel", "PanelContainer", panel_box)

	var bar_bg: StyleBoxTexture = AssetAtlas.make_nine_slice("bar_bg_9s", 2.0, 2.0, 2.0, 2.0)
	var bar_fill: StyleBoxTexture = AssetAtlas.make_nine_slice("bar_fill_cyan_9s", 2.0, 2.0, 2.0, 2.0)
	var shield_warning_fill: StyleBoxTexture = AssetAtlas.make_nine_slice("bar_fill_red_9s", 2.0, 2.0, 2.0, 2.0)
	var heat_ready_fill: StyleBoxTexture = AssetAtlas.make_nine_slice("bar_fill_amber_9s", 2.0, 2.0, 2.0, 2.0)
	var heat_overheat_fill: StyleBoxTexture = AssetAtlas.make_nine_slice("bar_fill_red_9s", 2.0, 2.0, 2.0, 2.0)

	theme.set_stylebox("background", "ProgressBar", bar_bg)
	theme.set_stylebox("fill", "ProgressBar", bar_fill)

	var btn_normal: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_normal_9s", 12.0, 8.0, 12.0, 8.0)
	var btn_hover: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_hover_9s", 12.0, 8.0, 12.0, 8.0)
	var btn_pressed: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_pressed_9s", 12.0, 8.0, 12.0, 8.0)
	var btn_disabled: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_disabled_9s", 12.0, 8.0, 12.0, 8.0)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_hover)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)

	var station_btn_normal: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_normal_9s", 8.0, 6.0, 8.0, 6.0)
	var station_btn_hover: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_hover_9s", 8.0, 6.0, 8.0, 6.0)
	var station_btn_pressed: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_pressed_9s", 8.0, 6.0, 8.0, 6.0)
	var station_btn_disabled: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_disabled_9s", 8.0, 6.0, 8.0, 6.0)
	theme.set_stylebox("normal", "StationCompactButton", station_btn_normal)
	theme.set_stylebox("hover", "StationCompactButton", station_btn_hover)
	theme.set_stylebox("focus", "StationCompactButton", station_btn_hover)
	theme.set_stylebox("pressed", "StationCompactButton", station_btn_pressed)
	theme.set_stylebox("disabled", "StationCompactButton", station_btn_disabled)

	theme.set_constant("icon_max_width", "Button", 20)
	theme.set_constant("h_separation", "Button", 6)
	theme.set_constant("icon_max_width", "StationCompactButton", 18)
	theme.set_constant("h_separation", "StationCompactButton", 5)

	theme.set_color("font_color", "Button", Color(0.94, 0.99, 1.0, 1.0))
	theme.set_color("font_hover_color", "Button", Color(1.0, 1.0, 1.0, 1.0))
	theme.set_color("font_disabled_color", "Button", Color(0.58, 0.66, 0.74, 0.85))
	theme.set_color("font_color", "Label", Color(0.92, 0.97, 1.0, 1.0))
	theme.set_color("font_color", "HudCompactLabel", Color(0.92, 0.97, 1.0, 1.0))

	_register_station_drawer_variations(theme)

	_cached_bundle = ThemeBundle.new(
		theme,
		shield_warning_fill,
		heat_ready_fill,
		heat_overheat_fill
	)
	return _cached_bundle


static func _register_station_drawer_variations(theme: Theme) -> void:
	const AETHER_TEXT: Color = Color(0.56, 0.94, 1.0, 1.0)
	const LEGACY_TEXT: Color = Color(1.0, 0.84, 0.44, 1.0)
	const MAX_TEXT: Color = Color(0.62, 0.72, 0.80, 0.90)
	const STAT_TEXT: Color = Color(0.66, 0.84, 0.92, 1.0)
	const KEEP_TEXT: Color = Color(0.72, 0.89, 0.97, 1.0)
	const LAST_CHANCE_TITLE: Color = Color(1.0, 0.80, 0.36, 1.0)
	const UNPAID_TITLE: Color = Color(1.0, 0.48, 0.38, 1.0)

	theme.set_type_variation(&"UpgradePanel", &"PanelContainer")
	theme.set_stylebox("panel", "UpgradePanel", AssetAtlas.make_nine_slice("panel_card_9s", 8.0, 6.0, 8.0, 6.0))

	theme.set_type_variation(&"StationTopPanel", &"PanelContainer")
	theme.set_stylebox("panel", "StationTopPanel", AssetAtlas.make_nine_slice("panel_main_9s", 5.0, 4.0, 5.0, 4.0))

	theme.set_type_variation(&"UpgradeRowPanel", &"PanelContainer")
	theme.set_stylebox("panel", "UpgradeRowPanel", AssetAtlas.make_nine_slice("panel_row_9s", 6.0, 3.0, 6.0, 3.0))

	var tab_idle: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_normal_9s", 4.0, 2.0, 4.0, 2.0)
	var tab_idle_hover: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_hover_9s", 4.0, 2.0, 4.0, 2.0)
	var tab_active: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_accent_normal_9s", 4.0, 2.0, 4.0, 2.0)
	var tab_active_hover: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_accent_hover_9s", 4.0, 2.0, 4.0, 2.0)
	var compact_disabled: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_disabled_9s", 4.0, 2.0, 4.0, 2.0)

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

	var compact_btn_normal: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_normal_9s", 6.0, 2.0, 6.0, 2.0)
	var compact_btn_hover: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_hover_9s", 6.0, 2.0, 6.0, 2.0)
	var compact_btn_pressed: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_pressed_9s", 6.0, 2.0, 6.0, 2.0)
	theme.set_type_variation(&"UpgradeCompactButton", &"Button")
	theme.set_font_size("font_size", "UpgradeCompactButton", 18)
	theme.set_stylebox("normal", "UpgradeCompactButton", compact_btn_normal)
	theme.set_stylebox("hover", "UpgradeCompactButton", compact_btn_hover)
	theme.set_stylebox("focus", "UpgradeCompactButton", compact_btn_hover)
	theme.set_stylebox("pressed", "UpgradeCompactButton", compact_btn_pressed)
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

	theme.set_type_variation(&"BlackoutCardPanel", &"PanelContainer")
	theme.set_stylebox("panel", "BlackoutCardPanel", AssetAtlas.make_nine_slice("panel_warning_9s", 14.0, 10.0, 14.0, 10.0))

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

	var blackout_btn_normal: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_normal_9s", 10.0, 6.0, 10.0, 6.0)
	var blackout_btn_hover: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_hover_9s", 10.0, 6.0, 10.0, 6.0)
	var blackout_btn_pressed: StyleBoxTexture = AssetAtlas.make_nine_slice("btn_pressed_9s", 10.0, 6.0, 10.0, 6.0)
	theme.set_type_variation(&"BlackoutActionButton", &"Button")
	theme.set_font_size("font_size", "BlackoutActionButton", 18)
	theme.set_stylebox("normal", "BlackoutActionButton", blackout_btn_normal)
	theme.set_stylebox("hover", "BlackoutActionButton", blackout_btn_hover)
	theme.set_stylebox("focus", "BlackoutActionButton", blackout_btn_hover)
	theme.set_stylebox("pressed", "BlackoutActionButton", blackout_btn_pressed)
	theme.set_stylebox("disabled", "BlackoutActionButton", compact_disabled)

	# --- Mutation Perk Draft overlay variations (all fonts >= 18px) ---
	theme.set_type_variation(&"PerkDraftBackdropPanel", &"PanelContainer")
	theme.set_stylebox("panel", "PerkDraftBackdropPanel", AssetAtlas.make_nine_slice("panel_main_9s", 10.0, 8.0, 10.0, 8.0))

	theme.set_type_variation(&"PerkCardPanel", &"PanelContainer")
	theme.set_stylebox("panel", "PerkCardPanel", AssetAtlas.make_nine_slice("panel_card_9s", 10.0, 8.0, 10.0, 8.0))

	theme.set_type_variation(&"PerkCardBiomePanel", &"PanelContainer")
	theme.set_stylebox("panel", "PerkCardBiomePanel", AssetAtlas.make_nine_slice("panel_card_biome_9s", 10.0, 8.0, 10.0, 8.0))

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

	theme.set_type_variation(&"PerkSelectButton", &"Button")
	theme.set_font_size("font_size", "PerkSelectButton", 18)
	theme.set_stylebox("normal", "PerkSelectButton", AssetAtlas.make_nine_slice("btn_accent_normal_9s", 10.0, 6.0, 10.0, 6.0))
	theme.set_stylebox("hover", "PerkSelectButton", AssetAtlas.make_nine_slice("btn_accent_hover_9s", 10.0, 6.0, 10.0, 6.0))
	theme.set_stylebox("focus", "PerkSelectButton", AssetAtlas.make_nine_slice("btn_accent_hover_9s", 10.0, 6.0, 10.0, 6.0))
	theme.set_stylebox("pressed", "PerkSelectButton", blackout_btn_pressed)
	theme.set_stylebox("disabled", "PerkSelectButton", compact_disabled)

	# --- Dr. Nara Narrative Toast variations (all fonts >= 18px) ---
	theme.set_type_variation(&"NarrativeToastPanel", &"PanelContainer")
	theme.set_stylebox("panel", "NarrativeToastPanel", AssetAtlas.make_nine_slice("panel_card_9s", 10.0, 8.0, 10.0, 8.0))

	theme.set_type_variation(&"NarrativeSpeakerLabel", &"Label")
	theme.set_font_size("font_size", "NarrativeSpeakerLabel", 18)
	theme.set_color("font_color", "NarrativeSpeakerLabel", Color(0.34, 0.96, 0.92, 1.0))

	theme.set_type_variation(&"NarrativeLineLabel", &"Label")
	theme.set_font_size("font_size", "NarrativeLineLabel", 18)
	theme.set_color("font_color", "NarrativeLineLabel", Color(0.92, 0.98, 1.0, 1.0))

	# --- Act 1 Complete overlay variations (all fonts >= 18px) ---
	theme.set_type_variation(&"Act1CardPanel", &"PanelContainer")
	theme.set_stylebox("panel", "Act1CardPanel", AssetAtlas.make_nine_slice("panel_card_biome_9s", 14.0, 10.0, 14.0, 10.0))

	theme.set_type_variation(&"Act1NarrationPanel", &"PanelContainer")
	theme.set_stylebox("panel", "Act1NarrationPanel", AssetAtlas.make_nine_slice("panel_row_9s", 8.0, 6.0, 8.0, 6.0))

	theme.set_type_variation(&"Act1TitleLabel", &"Label")
	theme.set_font_size("font_size", "Act1TitleLabel", 22)
	theme.set_color("font_color", "Act1TitleLabel", Color(0.36, 0.98, 0.82, 1.0))

	theme.set_type_variation(&"Act1StatLabel", &"Label")
	theme.set_font_size("font_size", "Act1StatLabel", 18)
	theme.set_color("font_color", "Act1StatLabel", Color(0.92, 0.98, 1.0, 1.0))

	theme.set_type_variation(&"Act1ActionButton", &"Button")
	theme.set_font_size("font_size", "Act1ActionButton", 18)
	theme.set_stylebox("normal", "Act1ActionButton", AssetAtlas.make_nine_slice("btn_accent_normal_9s", 10.0, 6.0, 10.0, 6.0))
	theme.set_stylebox("hover", "Act1ActionButton", AssetAtlas.make_nine_slice("btn_accent_hover_9s", 10.0, 6.0, 10.0, 6.0))
	theme.set_stylebox("focus", "Act1ActionButton", AssetAtlas.make_nine_slice("btn_accent_hover_9s", 10.0, 6.0, 10.0, 6.0))
	theme.set_stylebox("pressed", "Act1ActionButton", blackout_btn_pressed)
	theme.set_stylebox("disabled", "Act1ActionButton", compact_disabled)

	# --- Accessibility Settings Overlay variations (Layer 11, all fonts >= 18px) ---
	theme.set_type_variation(&"SettingsCardPanel", &"PanelContainer")
	theme.set_stylebox("panel", "SettingsCardPanel", AssetAtlas.make_nine_slice("panel_card_9s", 16.0, 12.0, 16.0, 12.0))

	theme.set_type_variation(&"SettingsTitleLabel", &"Label")
	theme.set_font_size("font_size", "SettingsTitleLabel", 22)
	theme.set_color("font_color", "SettingsTitleLabel", Color(0.84, 0.98, 1.0, 1.0))

	theme.set_type_variation(&"SettingsRowLabel", &"Label")
	theme.set_font_size("font_size", "SettingsRowLabel", 18)
	theme.set_color("font_color", "SettingsRowLabel", Color(0.88, 0.95, 1.0, 1.0))

	theme.set_type_variation(&"SettingsValueLabel", &"Label")
	theme.set_font_size("font_size", "SettingsValueLabel", 18)
	theme.set_color("font_color", "SettingsValueLabel", AETHER_TEXT)

	theme.set_type_variation(&"SettingsActionButton", &"Button")
	theme.set_font_size("font_size", "SettingsActionButton", 18)
	theme.set_stylebox("normal", "SettingsActionButton", AssetAtlas.make_nine_slice("btn_normal_9s", 10.0, 4.0, 10.0, 4.0))
	theme.set_stylebox("hover", "SettingsActionButton", AssetAtlas.make_nine_slice("btn_hover_9s", 10.0, 4.0, 10.0, 4.0))
	theme.set_stylebox("focus", "SettingsActionButton", AssetAtlas.make_nine_slice("btn_hover_9s", 10.0, 4.0, 10.0, 4.0))
	theme.set_stylebox("pressed", "SettingsActionButton", AssetAtlas.make_nine_slice("btn_pressed_9s", 10.0, 4.0, 10.0, 4.0))
	theme.set_stylebox("disabled", "SettingsActionButton", compact_disabled)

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
