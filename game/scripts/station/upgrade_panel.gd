class_name UpgradePanel
extends PanelContainer
## Compact dark-glass upgrade drawer inspired by docs/ui-references/upgrade.png.
## Displays 4 tabs (RIG, RELAY, BIO, LEGACY) with exactly 3 rows visible per tab,
## 5-pip segmented progress bars, and crisp '+' buy buttons (zero emoji, zero Esc).

signal upgrade_purchase_requested(upgrade_id: String)
signal close_requested()

const PIP_COUNT: int = 5
const PIP_FILLED_AETHER: Color = Color(0.28, 0.88, 1.0, 1.0)
const PIP_FILLED_LEGACY: Color = Color(1.0, 0.80, 0.36, 1.0)
const PIP_EMPTY_COLOR: Color = Color(0.16, 0.24, 0.34, 0.88)

@onready var _currency_label: Label = %CurrencyLabel
@onready var _close_button: Button = %CloseButton
@onready var _tab_rig_button: Button = %TabRigButton
@onready var _tab_relay_button: Button = %TabRelayButton
@onready var _tab_bio_button: Button = %TabBioButton
@onready var _tab_legacy_button: Button = %TabLegacyButton
@onready var _rows_container: VBoxContainer = %RowsContainer

var _active_tab: String = UpgradeCatalog.TAB_RIG
var _economy_state: EconomyState = null
var _is_paused: bool = false
var _is_striking: bool = false
var _row_ids: Array[String] = ["", "", ""]
var _row_name_labels: Array[Label] = []
var _row_cost_labels: Array[Label] = []
var _row_stat_labels: Array[Label] = []
var _row_icons: Array[TextureRect] = []
var _row_buy_buttons: Array[Button] = []
var _row_pip_rects: Array[Array] = []
var _row_filled_counts: Array[int] = [0, 0, 0]
var _row_containers: Array[Control] = []
var _tab_buttons: Dictionary[String, Button] = {}
var _pip_empty_tex: AtlasTexture = null
var _pip_cyan_tex: AtlasTexture = null
var _pip_gold_tex: AtlasTexture = null


func _ready() -> void:
	_pip_empty_tex = AssetAtlas.get_ui_region("pip_empty")
	_pip_cyan_tex = AssetAtlas.get_ui_region("pip_filled_cyan")
	_pip_gold_tex = AssetAtlas.get_ui_region("pip_filled_gold")
	_tab_buttons = {
		UpgradeCatalog.TAB_RIG: _tab_rig_button,
		UpgradeCatalog.TAB_RELAY: _tab_relay_button,
		UpgradeCatalog.TAB_BIO: _tab_bio_button,
		UpgradeCatalog.TAB_LEGACY: _tab_legacy_button,
	}
	_tab_rig_button.pressed.connect(_on_tab_pressed.bind(UpgradeCatalog.TAB_RIG))
	_tab_relay_button.pressed.connect(_on_tab_pressed.bind(UpgradeCatalog.TAB_RELAY))
	_tab_bio_button.pressed.connect(_on_tab_pressed.bind(UpgradeCatalog.TAB_BIO))
	_tab_legacy_button.pressed.connect(_on_tab_pressed.bind(UpgradeCatalog.TAB_LEGACY))
	_close_button.pressed.connect(_on_close_pressed)
	_cache_row_nodes()
	_refresh_view()


func set_interaction_state(paused: bool, striking: bool) -> void:
	_is_paused = paused
	_is_striking = striking
	_refresh_view()


func refresh_from_economy(economy: EconomyState) -> void:
	_economy_state = economy
	_refresh_view()


func select_tab(tab_id: String) -> void:
	if not UpgradeCatalog.TABS.has(tab_id):
		return
	_active_tab = tab_id
	_refresh_view()


func get_active_tab() -> String:
	return _active_tab


func get_currency_text() -> String:
	return _currency_label.text if _currency_label != null else ""


func get_visible_row_count() -> int:
	var count: int = 0
	for row_ctrl: Control in _row_containers:
		if row_ctrl != null and row_ctrl.visible:
			count += 1
	return count


func get_row_upgrade_id(index: int) -> String:
	if index < 0 or index >= _row_ids.size():
		return ""
	return _row_ids[index]


func get_row_buy_button(index: int) -> Button:
	if index < 0 or index >= _row_buy_buttons.size():
		return null
	return _row_buy_buttons[index]


func get_row_filled_pips(index: int) -> int:
	if index < 0 or index >= _row_filled_counts.size():
		return 0
	return _row_filled_counts[index]


func get_close_button() -> Button:
	return _close_button


func get_tab_button(tab_id: String) -> Button:
	return _tab_buttons.get(tab_id, null) as Button


func focus_first_interactive() -> void:
	if not visible or _is_paused or _is_striking:
		return
	var tab_btn: Button = get_tab_button(_active_tab)
	if tab_btn != null and not tab_btn.disabled:
		tab_btn.grab_focus()
		return
	if _close_button != null and not _close_button.disabled:
		_close_button.grab_focus()


func _cache_row_nodes() -> void:
	_row_containers.clear()
	_row_name_labels.clear()
	_row_cost_labels.clear()
	_row_stat_labels.clear()
	_row_icons.clear()
	_row_buy_buttons.clear()
	_row_pip_rects.clear()
	if _rows_container == null:
		return
	for i: int in range(_rows_container.get_child_count()):
		var row_panel := _rows_container.get_child(i) as Control
		if row_panel == null:
			continue
		var name_lbl := row_panel.find_child("NameLabel", true, false) as Label
		var cost_lbl := row_panel.find_child("CostLabel", true, false) as Label
		var stat_lbl := row_panel.find_child("StatLabel", true, false) as Label
		var buy_btn := row_panel.find_child("BuyButton", true, false) as Button
		var pip_box := row_panel.find_child("PipBox", true, false) as HBoxContainer
		var row_hbox := row_panel.find_child("RowHBox", true, false) as HBoxContainer
		if name_lbl == null or cost_lbl == null or stat_lbl == null or buy_btn == null or pip_box == null:
			continue
		var row_icon: TextureRect = null
		if row_hbox != null:
			row_icon = TextureRect.new()
			row_icon.name = "UpgradeIcon"
			row_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			row_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			row_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row_icon.custom_minimum_size = Vector2(26.0, 26.0)
			row_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_hbox.add_child(row_icon)
			row_hbox.move_child(row_icon, 0)
		var row_idx: int = _row_buy_buttons.size()
		_row_containers.append(row_panel)
		_row_name_labels.append(name_lbl)
		_row_cost_labels.append(cost_lbl)
		_row_stat_labels.append(stat_lbl)
		_row_icons.append(row_icon)
		_row_buy_buttons.append(buy_btn)
		buy_btn.pressed.connect(_on_buy_button_pressed.bind(row_idx))
		var pips: Array[TextureRect] = []
		for j: int in range(pip_box.get_child_count()):
			var pip_node := pip_box.get_child(j)
			if pip_node is ColorRect:
				var pip_rect := pip_node as ColorRect
				pip_rect.color = Color(0.0, 0.0, 0.0, 0.0)
				var tex_rect := TextureRect.new()
				tex_rect.name = "PipTex"
				tex_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
				tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
				pip_rect.add_child(tex_rect)
				pips.append(tex_rect)
		_row_pip_rects.append(pips)


func _refresh_view() -> void:
	if _currency_label == null:
		return
	var controls_blocked: bool = _is_paused or _is_striking
	var aether: int = _economy_state.aether_energy if _economy_state != null else 0
	var legacy: int = _economy_state.legacy_points if _economy_state != null else 0
	if _active_tab == UpgradeCatalog.TAB_LEGACY:
		_currency_label.text = "LEGACY: %d" % legacy
		_currency_label.theme_type_variation = &"UpgradeHeaderLegacyLabel"
	elif _active_tab == UpgradeCatalog.TAB_BIO:
		_currency_label.text = "AETHER: %d | LEGACY: %d" % [aether, legacy]
		_currency_label.theme_type_variation = &"UpgradeHeaderAetherLabel"
	else:
		_currency_label.text = "AETHER: %d" % aether
		_currency_label.theme_type_variation = &"UpgradeHeaderAetherLabel"

	if _close_button != null:
		_close_button.disabled = controls_blocked

	for tab_id: String in UpgradeCatalog.TABS:
		var btn: Button = get_tab_button(tab_id)
		if btn == null:
			continue
		var is_active: bool = tab_id == _active_tab
		btn.disabled = controls_blocked
		btn.set_pressed_no_signal(is_active)
		btn.theme_type_variation = &"UpgradeTabActiveButton" if is_active else &"UpgradeTabButton"

	var defs: Array[UpgradeCatalog.UpgradeDef] = UpgradeCatalog.get_upgrades_for_tab(_active_tab)
	var lost_buy_focus_idx: int = -1
	for i: int in range(_row_containers.size()):
		var row_ctrl: Control = _row_containers[i]
		if i >= defs.size():
			row_ctrl.visible = false
			_row_ids[i] = ""
			_row_filled_counts[i] = 0
			continue
		row_ctrl.visible = true
		var def: UpgradeCatalog.UpgradeDef = defs[i]
		_row_ids[i] = def.id
		var level: int = _economy_state.get_upgrade_level(def.id) if _economy_state != null else 0
		var next_cost: int = UpgradeCatalog.get_cost_for_next_level(def.id, level)
		var can_buy: bool = (
			not controls_blocked
			and _economy_state != null
			and _economy_state.can_purchase_upgrade(def.id)
		)
		var is_legacy_row: bool = def.currency == UpgradeCatalog.CURRENCY_LEGACY
		_row_name_labels[i].text = "%s (PERM)" % def.display_name if def.is_permanent else def.display_name
		_row_stat_labels[i].text = def.short_stat
		if i < _row_icons.size() and _row_icons[i] != null:
			_row_icons[i].texture = AssetAtlas.get_upgrade_icon(def.id)

		if next_cost < 0:
			_row_cost_labels[i].text = "MAX"
			_row_cost_labels[i].theme_type_variation = &"UpgradeCostMaxLabel"
		elif is_legacy_row:
			_row_cost_labels[i].text = "%d Legacy" % next_cost
			_row_cost_labels[i].theme_type_variation = &"UpgradeCostLegacyLabel"
		else:
			_row_cost_labels[i].text = "%d" % next_cost
			_row_cost_labels[i].theme_type_variation = &"UpgradeCostAetherLabel"

		var filled: int = clampi(level, 0, PIP_COUNT)
		_row_filled_counts[i] = filled
		var pips: Array = _row_pip_rects[i]
		var fill_tex: AtlasTexture = _pip_gold_tex if is_legacy_row else _pip_cyan_tex
		for j: int in range(pips.size()):
			var pip_tex := pips[j] as TextureRect
			if pip_tex != null:
				pip_tex.texture = fill_tex if j < filled else _pip_empty_tex

		var buy_btn: Button = _row_buy_buttons[i]
		var had_focus: bool = buy_btn.has_focus()
		buy_btn.disabled = not can_buy
		if not can_buy and had_focus:
			lost_buy_focus_idx = i
			buy_btn.release_focus()

	if lost_buy_focus_idx >= 0 and visible and not controls_blocked:
		_focus_fallback_after_buy(lost_buy_focus_idx)


func _focus_fallback_after_buy(_disabled_index: int) -> void:
	for buy_btn: Button in _row_buy_buttons:
		if buy_btn != null and buy_btn.visible and not buy_btn.disabled:
			buy_btn.grab_focus()
			return
	focus_first_interactive()


func _on_tab_pressed(tab_id: String) -> void:
	if _is_paused or _is_striking:
		return
	select_tab(tab_id)


func _on_buy_button_pressed(row_index: int) -> void:
	if _is_paused or _is_striking:
		return
	var upgrade_id: String = get_row_upgrade_id(row_index)
	if upgrade_id.is_empty():
		return
	upgrade_purchase_requested.emit(upgrade_id)


func _on_close_pressed() -> void:
	if _is_paused or _is_striking:
		return
	close_requested.emit()
