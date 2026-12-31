class_name Act1CompleteOverlay
extends Control
## Act 1 completion overlay rendered inside StationHub (Layer 5), strictly
## below PauseOverlay (Layer 10). Mutually exclusive with UpgradePanel,
## BlackoutOverlay, and PerkDraftOverlay. Reuses DrNaraPortrait directly so the
## closing line is never duplicated as a floating NarrativeToast.

signal continue_endless_requested()
signal new_cycle_requested()
signal steam_link_requested()

const REPEAT_CYCLE_SPEAKER: String = "CYCLE LOG"
const REPEAT_CYCLE_LINE: String = "Cycle cleared. Legacy Points and biomes carried forward."
const STACK_BUTTONS_WIDTH_THRESHOLD: float = 640.0

@onready var _card_panel: PanelContainer = %CardPanel
@onready var _title_label: Label = %TitleLabel
@onready var _earth_stat_label: Label = %EarthStatLabel
@onready var _nebula_stat_label: Label = %NebulaStatLabel
@onready var _legacy_stat_label: Label = %LegacyStatLabel
@onready var _biomes_stat_label: Label = %BiomesStatLabel
@onready var _speaker_label: Label = %SpeakerLabel
@onready var _line_label: Label = %LineLabel
@onready var _actions_box: BoxContainer = %ActionsBox
@onready var _continue_endless_button: Button = %ContinueEndlessButton
@onready var _new_cycle_button: Button = %NewCycleButton
@onready var _steam_button: Button = %SteamButton

var _is_paused: bool = false
var _external_links_allowed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_continue_endless_button.pressed.connect(_on_continue_endless_pressed)
	_new_cycle_button.pressed.connect(_on_new_cycle_pressed)
	_steam_button.pressed.connect(_on_steam_pressed)
	resized.connect(_update_actions_layout)
	_update_actions_layout()
	visible = false


func configure_overlay(
	restoration: float,
	depletion: float,
	legacy_points: int,
	discovered_biome_count: int,
	is_repeat_cycle: bool,
	external_links_allowed: bool,
	paused: bool
) -> void:
	_is_paused = paused
	_external_links_allowed = external_links_allowed
	if _title_label != null:
		_title_label.text = "CYCLE COMPLETE" if is_repeat_cycle else "ACT 1 COMPLETE"
	if _earth_stat_label != null:
		_earth_stat_label.text = "Earth: %.1f%%" % (clampf(restoration, 0.0, 1.0) * 100.0)
	if _nebula_stat_label != null:
		_nebula_stat_label.text = "Depleted: %.1f%%" % (clampf(depletion, 0.0, 1.0) * 100.0)
	if _legacy_stat_label != null:
		_legacy_stat_label.text = "Legacy: %d" % maxi(0, legacy_points)
	if _biomes_stat_label != null:
		_biomes_stat_label.text = "Biomes: %d/%d" % [maxi(0, discovered_biome_count), _count_catalog_biomes()]
	if _speaker_label != null:
		_speaker_label.text = REPEAT_CYCLE_SPEAKER if is_repeat_cycle else NarrativeCatalog.get_speaker_label()
	if _line_label != null:
		_line_label.text = REPEAT_CYCLE_LINE if is_repeat_cycle else NarrativeCatalog.get_line(NarrativeCatalog.BEAT_ACT1_COMPLETE)
	visible = true
	_update_actions_layout()
	_sync_buttons()
	if not _is_paused:
		focus_primary_button()


func hide_overlay() -> void:
	visible = false
	_sync_buttons()


func set_paused(paused: bool) -> void:
	_is_paused = paused
	_sync_buttons()


func focus_primary_button() -> void:
	if not visible or _is_paused:
		return
	if _continue_endless_button != null and not _continue_endless_button.disabled:
		_continue_endless_button.grab_focus()


func get_card_panel() -> PanelContainer:
	return _card_panel


func get_title_text() -> String:
	return _title_label.text if _title_label != null else ""


func get_stats_summary_text() -> String:
	var parts: Array[String] = []
	if _earth_stat_label != null:
		parts.append(_earth_stat_label.text)
	if _nebula_stat_label != null:
		parts.append(_nebula_stat_label.text)
	if _legacy_stat_label != null:
		parts.append(_legacy_stat_label.text)
	if _biomes_stat_label != null:
		parts.append(_biomes_stat_label.text)
	return " | ".join(parts)


func get_narrative_line_text() -> String:
	return _line_label.text if _line_label != null else ""


func get_continue_endless_button() -> Button:
	return _continue_endless_button


func get_new_cycle_button() -> Button:
	return _new_cycle_button


func get_steam_button() -> Button:
	return _steam_button


static func _count_catalog_biomes() -> int:
	var seen: Dictionary[String, bool] = {}
	for def: PerkCatalog.PerkDef in PerkCatalog.get_all_defs():
		if not def.biome_id.is_empty():
			seen[def.biome_id] = true
	return seen.size()


func _update_actions_layout() -> void:
	if _actions_box == null:
		return
	_actions_box.vertical = size.x < STACK_BUTTONS_WIDTH_THRESHOLD


func _sync_buttons() -> void:
	var controls_disabled: bool = _is_paused or not visible
	if _continue_endless_button != null:
		_continue_endless_button.disabled = controls_disabled
		if controls_disabled:
			_continue_endless_button.release_focus()
	if _new_cycle_button != null:
		_new_cycle_button.disabled = controls_disabled
		if controls_disabled:
			_new_cycle_button.release_focus()
	if _steam_button != null:
		_steam_button.visible = _external_links_allowed
		_steam_button.disabled = controls_disabled or not _external_links_allowed
		if _steam_button.disabled:
			_steam_button.release_focus()


func _on_continue_endless_pressed() -> void:
	if _is_paused or not visible:
		return
	continue_endless_requested.emit()


func _on_new_cycle_pressed() -> void:
	if _is_paused or not visible:
		return
	new_cycle_requested.emit()


func _on_steam_pressed() -> void:
	if _is_paused or not visible or not _external_links_allowed:
		return
	steam_link_requested.emit()
