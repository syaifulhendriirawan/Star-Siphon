class_name PerkDraftOverlay
extends Control
## 1-of-3 Mutation Perk draft overlay rendered inside StationHub (Layer 5),
## strictly below PauseOverlay (Layer 10). Adapts between 3 side-by-side cards
## (width >= 760px, including 800x450) and 3 stacked cards (width < 760px, 720x720).

signal perk_selected_requested(perk_id: String)

const STACK_VERTICAL_WIDTH_THRESHOLD: float = 760.0

@onready var _header_label: Label = %HeaderLabel
@onready var _cards_box: BoxContainer = %CardsBox

var _cards: Array[PanelContainer] = []
var _tag_labels: Array[Label] = []
var _stack_labels: Array[Label] = []
var _perk_icons: Array[TextureRect] = []
var _title_labels: Array[Label] = []
var _desc_labels: Array[Label] = []
var _select_buttons: Array[Button] = []
var _perk_ids: Array[String] = ["", "", ""]
var _is_paused: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cache_card_nodes()
	resized.connect(_update_orientation)
	_update_orientation()
	visible = false


func configure_draft(
	options: Array[String],
	pending_count: int,
	economy: EconomyState,
	paused: bool
) -> void:
	_is_paused = paused
	if _header_label != null:
		if pending_count > 1:
			_header_label.text = "MUTATION PERK (%d LEFT)" % pending_count
		else:
			_header_label.text = "CHOOSE MUTATION PERK"

	for i: int in range(_cards.size()):
		var card: PanelContainer = _cards[i]
		if i >= options.size():
			card.visible = false
			_perk_ids[i] = ""
			continue
		var perk_id: String = options[i]
		var def: PerkCatalog.PerkDef = PerkCatalog.get_perk_def(perk_id)
		if def == null:
			card.visible = false
			_perk_ids[i] = ""
			continue
		card.visible = true
		_perk_ids[i] = perk_id
		var is_biome: bool = def.accent_kind == PerkCatalog.ACCENT_BIOME
		card.theme_type_variation = &"PerkCardBiomePanel" if is_biome else &"PerkCardPanel"
		_tag_labels[i].text = def.role_tag
		_tag_labels[i].theme_type_variation = &"PerkTagBiomeLabel" if is_biome else &"PerkTagTacticalLabel"
		var stacks: int = economy.get_perk_stacks(perk_id) if economy != null else 0
		_stack_labels[i].text = "NEXT x%d" % (stacks + 1) if stacks > 0 else "NEW"
		_title_labels[i].text = def.display_name
		_desc_labels[i].text = def.short_desc
		if i < _perk_icons.size() and _perk_icons[i] != null:
			_perk_icons[i].texture = AssetAtlas.get_perk_icon(perk_id)

	visible = true
	_update_orientation()
	_sync_buttons()
	if not _is_paused:
		focus_first_button()


func hide_draft() -> void:
	visible = false
	for i: int in range(_perk_ids.size()):
		_perk_ids[i] = ""
	_sync_buttons()


func set_paused(paused: bool) -> void:
	_is_paused = paused
	_sync_buttons()


func focus_first_button() -> void:
	if not visible or _is_paused:
		return
	for btn: Button in _select_buttons:
		if btn != null and btn.visible and not btn.disabled:
			btn.grab_focus()
			return


func is_stacked_vertical() -> bool:
	return _cards_box != null and _cards_box.vertical


func get_card_count() -> int:
	var count: int = 0
	for card: PanelContainer in _cards:
		if card != null and card.visible:
			count += 1
	return count


func get_card_perk_id(index: int) -> String:
	if index < 0 or index >= _perk_ids.size():
		return ""
	return _perk_ids[index]


func get_select_button(index: int) -> Button:
	if index < 0 or index >= _select_buttons.size():
		return null
	return _select_buttons[index]


func get_header_text() -> String:
	return _header_label.text if _header_label != null else ""


func _cache_card_nodes() -> void:
	_cards.clear()
	_tag_labels.clear()
	_stack_labels.clear()
	_perk_icons.clear()
	_title_labels.clear()
	_desc_labels.clear()
	_select_buttons.clear()
	if _cards_box == null:
		return
	for i: int in range(_cards_box.get_child_count()):
		var card := _cards_box.get_child(i) as PanelContainer
		if card == null:
			continue
		var meta_row := card.find_child("MetaRow", true, false) as HBoxContainer
		var tag_lbl := card.find_child("TagLabel", true, false) as Label
		var stack_lbl := card.find_child("StackLabel", true, false) as Label
		var title_lbl := card.find_child("TitleLabel", true, false) as Label
		var desc_lbl := card.find_child("DescLabel", true, false) as Label
		var select_btn := card.find_child("SelectButton", true, false) as Button
		if tag_lbl == null or stack_lbl == null or title_lbl == null or desc_lbl == null or select_btn == null:
			continue
		var perk_icon: TextureRect = null
		if meta_row != null:
			perk_icon = TextureRect.new()
			perk_icon.name = "PerkIcon"
			perk_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			perk_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			perk_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			perk_icon.custom_minimum_size = Vector2(28.0, 28.0)
			perk_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			perk_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			meta_row.add_child(perk_icon)
			meta_row.move_child(perk_icon, 0)
		var idx: int = _select_buttons.size()
		_cards.append(card)
		_tag_labels.append(tag_lbl)
		_stack_labels.append(stack_lbl)
		_perk_icons.append(perk_icon)
		_title_labels.append(title_lbl)
		_desc_labels.append(desc_lbl)
		_select_buttons.append(select_btn)
		select_btn.pressed.connect(_on_select_pressed.bind(idx))


func _update_orientation() -> void:
	if _cards_box == null:
		return
	var should_stack: bool = size.x < STACK_VERTICAL_WIDTH_THRESHOLD
	_cards_box.vertical = should_stack
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER


func _sync_buttons() -> void:
	for i: int in range(_select_buttons.size()):
		var btn: Button = _select_buttons[i]
		if btn == null:
			continue
		var valid_card: bool = i < _perk_ids.size() and not _perk_ids[i].is_empty()
		var disabled_state: bool = _is_paused or not visible or not valid_card
		btn.disabled = disabled_state
		if disabled_state:
			btn.release_focus()


func _on_select_pressed(card_index: int) -> void:
	if _is_paused or not visible:
		return
	var perk_id: String = get_card_perk_id(card_index)
	if perk_id.is_empty():
		return
	perk_selected_requested.emit(perk_id)
