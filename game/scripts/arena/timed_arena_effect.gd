class_name TimedArenaEffect
extends Node2D
## Base class for lightweight world-space arena visual effects that pause
## cleanly and free themselves once their lifetime expires.

@export var duration: float = 0.30

var _elapsed: float = 0.0
var _paused: bool = false


func set_paused(paused: bool) -> void:
	_paused = paused


func is_paused() -> bool:
	return _paused


func _reset_timer() -> void:
	_elapsed = 0.0
	queue_redraw()


func _get_progress() -> float:
	return clampf(_elapsed / maxf(0.01, duration), 0.0, 1.0)


func _process(delta: float) -> void:
	if _paused:
		return
	_elapsed += delta
	if _elapsed >= duration:
		queue_free()
		return
	queue_redraw()
