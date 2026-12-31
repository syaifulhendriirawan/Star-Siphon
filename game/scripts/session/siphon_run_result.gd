class_name SiphonRunResult
extends RefCounted
## Immutable-style summary payload produced when a Siphon Run finishes.

var star_shards_collected: int = 0
var duration_seconds: float = 0.0
var elapsed_seconds: float = 0.0
var time_remaining: float = 0.0
var end_reason: String = ""
var crystals_shattered: int = 0


func _init(
	shards: int = 0,
	duration: float = 0.0,
	elapsed: float = 0.0,
	remaining: float = 0.0,
	reason: String = "",
	shattered: int = 0
) -> void:
	star_shards_collected = shards
	duration_seconds = duration
	elapsed_seconds = elapsed
	time_remaining = remaining
	end_reason = reason
	crystals_shattered = shattered
