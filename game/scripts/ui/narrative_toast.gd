class_name NarrativeToast
extends CanvasLayer
## Non-blocking Dr. Nara micro-narration toast (Layer 9: above StationHub
## Layer 5 and strictly below SiphonRunHud / PauseOverlay Layer 10).
## Every Control uses MOUSE_FILTER_IGNORE so steering, touch, and clicks pass through.

const DISPLAY_DURATION_SEC: float = 4.5
const RUN_TOP_OFFSET: float = 90.0
const STATION_TOP_OFFSET_WIDE: float = 96.0
const STATION_TOP_OFFSET_NARROW: float = 140.0
const RIGHT_MARGIN: float = 12.0
const BOTTOM_SAFE_GAP: float = 110.0
const MIN_TOAST_WIDTH: float = 280.0
const MAX_TOAST_WIDTH: float = 380.0

@onready var _toast_root: Control = $ToastRoot
@onready var _panel: PanelContainer = %ToastPanel
@onready var _speaker_label: Label = %SpeakerLabel
@onready var _line_label: Label = %LineLabel

var _active_beat_id: String = ""
var _remaining_sec: float = 0.0
var _is_paused: bool = false
var _temporarily_hidden: bool = false
var _in_station: bool = false


func _ready() -> void:
	layer = 9
	var built: ScifiTheme.ThemeBundle = ScifiTheme.build_hud_theme()
	if _toast_root != null:
		_toast_root.theme = built.theme
		_toast_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_enforce_ignore_recursive(_toast_root)
		_toast_root.resized.connect(_layout_toast)
	if _speaker_label != null:
		_speaker_label.text = NarrativeCatalog.get_speaker_label()
	if _panel != null:
		_panel.visible = false
	_layout_toast()


func _process(delta: float) -> void:
	step_timer(delta)


func show_beat(beat_id: String, line_text: String, paused: bool = false) -> void:
	if beat_id.is_empty() or line_text.is_empty():
		return
	_active_beat_id = beat_id
	_remaining_sec = DISPLAY_DURATION_SEC
	_is_paused = paused
	if _speaker_label != null:
		_speaker_label.text = NarrativeCatalog.get_speaker_label()
	if _line_label != null:
		_line_label.text = line_text
	if _panel != null:
		_panel.visible = not _temporarily_hidden
	_enforce_ignore_recursive(_toast_root)
	_layout_toast()


func hide_toast() -> void:
	_active_beat_id = ""
	_remaining_sec = 0.0
	_temporarily_hidden = false
	if _panel != null:
		_panel.visible = false


func set_temporarily_hidden(hidden: bool) -> void:
	if _temporarily_hidden == hidden:
		return
	_temporarily_hidden = hidden
	if _panel != null:
		_panel.visible = (not hidden) and (not _active_beat_id.is_empty()) and (_remaining_sec > 0.0)


func set_paused(paused: bool) -> void:
	_is_paused = paused


func set_layout_context(in_station: bool) -> void:
	_in_station = in_station
	_layout_toast()


func step_timer(dt: float) -> void:
	if _is_paused or _remaining_sec <= 0.0 or _panel == null or not _panel.visible:
		return
	if dt <= 0.0:
		return
	_remaining_sec = maxf(0.0, _remaining_sec - dt)
	if _remaining_sec <= 0.0:
		hide_toast()


func is_toast_visible() -> bool:
	return _panel != null and _panel.visible


func get_active_beat_id() -> String:
	return _active_beat_id


func get_active_line_text() -> String:
	return _line_label.text if _line_label != null else ""


func get_remaining_sec() -> float:
	return _remaining_sec


func get_toast_root() -> Control:
	return _toast_root


func get_panel_global_rect() -> Rect2:
	return _panel.get_global_rect() if _panel != null else Rect2()


func _layout_toast() -> void:
	if _toast_root == null or _panel == null:
		return
	var vp_size: Vector2 = _toast_root.size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var target_w: float = clampf(vp_size.x * 0.44, MIN_TOAST_WIDTH, MAX_TOAST_WIDTH)
	target_w = minf(target_w, maxf(0.0, vp_size.x - RIGHT_MARGIN * 2.0))
	var top_y: float = RUN_TOP_OFFSET
	if _in_station:
		top_y = STATION_TOP_OFFSET_NARROW if vp_size.x < ScifiTheme.NARROW_WIDTH_THRESHOLD else STATION_TOP_OFFSET_WIDE
	var max_h: float = maxf(68.0, vp_size.y - BOTTOM_SAFE_GAP - top_y)
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.offset_left = -RIGHT_MARGIN - target_w
	_panel.offset_right = -RIGHT_MARGIN
	var min_h: float = _panel.get_combined_minimum_size().y
	var target_h: float = minf(maxf(min_h, 76.0), max_h)
	_panel.offset_top = top_y
	_panel.offset_bottom = top_y + target_h


func _enforce_ignore_recursive(root_ctrl: Control) -> void:
	if root_ctrl == null:
		return
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node: Node in root_ctrl.find_children("*", "Control", true, false):
		var c := node as Control
		if c != null:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
