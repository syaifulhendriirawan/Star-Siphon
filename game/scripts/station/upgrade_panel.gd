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
const COST_AETHER_COLOR: Color = Color(0.56, 0.94, 1.0, 1.0)
const COST_LEGACY_COLOR: Color = Color(1.0, 0.84, 0.44, 1.0)
const COST_MAX_COLOR: Color = Color(0.62, 0.72, 0.80, 0.90)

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
var _row_buy_buttons: Array[Button] = []
var _row_pip_rects: Array[Array] = []
var _row_filled_counts: Array[int] = [0, 0, 0]
var _row_containers: Array[Control] = []
var _tab_buttons: Dictionary[String, Button] = {}
var _active_tab_style: StyleBoxFlat = null
var _idle_tab_style: StyleBoxFlat = null


func _ready() -> void:
	_apply_panel_styles()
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


func _cache_row_nodes() -> void:
	_row_containers.clear()
	_row_name_labels.clear()
	_row_cost_labels.clear()
	_row_stat_labels.clear()
	_row_buy_buttons.clear()
	_row_pip_rects.clear()
	if _rows_container == null:
		return
	for i: int in range(_rows_container.get_child_count()):
		var row_panel := _rows_container.get_child(i) as Control
		if row_panel == null:
			continue
		_row_containers.append(row_panel)
		_row_name_labels.append(row_panel.get_node("RowHBox/InfoVBox/TopLine/NameLabel") as Label)
		_row_cost_labels.append(row_panel.get_node("RowHBox/InfoVBox/TopLine/CostLabel") as Label)
		_row_stat_labels.append(row_panel.get_node("RowHBox/InfoVBox/BottomLine/StatLabel") as Label)
		var buy_btn := row_panel.get_node("RowHBox/BuyButton") as Button
		_row_buy_buttons.append(buy_btn)
		buy_btn.pressed.connect(_on_buy_button_pressed.bind(i))
		var pip_box := row_panel.get_node("RowHBox/InfoVBox/BottomLine/PipBox") as HBoxContainer
		var pips: Array[ColorRect] = []
		for j: int in range(pip_box.get_child_count()):
			var pip_rect := pip_box.get_child(j) as ColorRect
			if pip_rect != null:
				pips.append(pip_rect)
		_row_pip_rects.append(pips)


func _apply_panel_styles() -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.04, 0.07, 0.13, 0.94)
	bg.border_color = Color(0.28, 0.78, 0.94, 0.78)
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(8)
	bg.content_margin_left = 10.0
	bg.content_margin_right = 10.0
	bg.content_margin_top = 6.0
	bg.content_margin_bottom = 6.0
	add_theme_stylebox_override("panel", bg)

	var row_box := StyleBoxFlat.new()
	row_box.bg_color = Color(0.08, 0.13, 0.22, 0.86)
	row_box.border_color = Color(0.20, 0.36, 0.50, 0.58)
	row_box.set_border_width_all(1)
	row_box.set_corner_radius_all(5)
	row_box.content_margin_left = 8.0
	row_box.content_margin_right = 8.0
	row_box.content_margin_top = 4.0
	row_box.content_margin_bottom = 4.0
	if _rows_container != null:
		for child: Node in _rows_container.get_children():
			if child is PanelContainer:
				(child as PanelContainer).add_theme_stylebox_override("panel", row_box)

	_active_tab_style = StyleBoxFlat.new()
	_active_tab_style.bg_color = Color(0.14, 0.34, 0.50, 0.98)
	_active_tab_style.border_color = Color(0.50, 0.94, 1.0, 0.95)
	_active_tab_style.set_border_width_all(2)
	_active_tab_style.set_corner_radius_all(4)
	_active_tab_style.content_margin_left = 6.0
	_active_tab_style.content_margin_right = 6.0
	_active_tab_style.content_margin_top = 3.0
	_active_tab_style.content_margin_bottom = 3.0

	_idle_tab_style = _active_tab_style.duplicate() as StyleBoxFlat
	_idle_tab_style.bg_color = Color(0.08, 0.14, 0.23, 0.90)
	_idle_tab_style.border_color = Color(0.26, 0.44, 0.58, 0.65)
	_idle_tab_style.set_border_width_all(1)


func _refresh_view() -> void:
	if _currency_label == null:
		return
	var controls_blocked: bool = _is_paused or _is_striking
	var is_legacy_tab: bool = _active_tab == UpgradeCatalog.TAB_LEGACY
	var aether: int = _economy_state.aether_energy if _economy_state != null else 0
	var legacy: int = _economy_state.legacy_points if _economy_state != null else 0
	if is_legacy_tab:
		_currency_label.text = "LEGACY: %d" % legacy
		_currency_label.add_theme_color_override("font_color", COST_LEGACY_COLOR)
	else:
		_currency_label.text = "AETHER: %d" % aether
		_currency_label.add_theme_color_override("font_color", COST_AETHER_COLOR)

	if _close_button != null:
		_close_button.disabled = controls_blocked

	for tab_id: String in UpgradeCatalog.TABS:
		var btn: Button = get_tab_button(tab_id)
		if btn == null:
			continue
		btn.disabled = controls_blocked
		btn.set_pressed_no_signal(tab_id == _active_tab)
		var style: StyleBoxFlat = _active_tab_style if tab_id == _active_tab else _idle_tab_style
		if style != null:
			btn.add_theme_stylebox_override("normal", style)

	var defs: Array[UpgradeCatalog.UpgradeDef] = UpgradeCatalog.get_upgrades_for_tab(_active_tab)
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
		_row_name_labels[i].text = def.display_name
		_row_stat_labels[i].text = def.short_stat

		if next_cost < 0:
			_row_cost_labels[i].text = "MAX"
			_row_cost_labels[i].add_theme_color_override("font_color", COST_MAX_COLOR)
		elif is_legacy_row:
			_row_cost_labels[i].text = "%d LEG" % next_cost
			_row_cost_labels[i].add_theme_color_override("font_color", COST_LEGACY_COLOR)
		else:
			_row_cost_labels[i].text = "%d" % next_cost
			_row_cost_labels[i].add_theme_color_override("font_color", COST_AETHER_COLOR)

		var filled: int = clampi(level, 0, PIP_COUNT)
		_row_filled_counts[i] = filled
		var pips: Array = _row_pip_rects[i]
		var fill_color: Color = PIP_FILLED_LEGACY if is_legacy_row else PIP_FILLED_AETHER
		for j: int in range(pips.size()):
			var pip_rect := pips[j] as ColorRect
			if pip_rect != null:
				pip_rect.color = fill_color if j < filled else PIP_EMPTY_COLOR

		var buy_btn: Button = _row_buy_buttons[i]
		buy_btn.disabled = not can_buy
		if not can_buy:
			buy_btn.release_focus()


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
	close_requested.emit()
