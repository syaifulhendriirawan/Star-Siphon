class_name DrNaraPortrait
extends Control
## Shared refined pixel-art portrait for Dr. Nara (Version A — locked 64x64).
## Reused in both NarrativeToast and Act1CompleteOverlay so there is a single
## visual source of truth across all screens.

var _texture_rect: TextureRect = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(64.0, 64.0)
	_texture_rect = get_node_or_null("PortraitTexture") as TextureRect
	if _texture_rect == null:
		_texture_rect = TextureRect.new()
		_texture_rect.name = "PortraitTexture"
		_texture_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_texture_rect)
	_texture_rect.texture = AssetAtlas.get_ui_region("portrait_dr_nara")
	_texture_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
