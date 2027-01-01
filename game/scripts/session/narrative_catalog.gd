class_name NarrativeCatalog
extends RefCounted
## Single source of truth for Dr. Nara's 4 brief English micro-narration beats.
## Each line stays <= 8-10 words, strictly 1 sentence, zero emoji / banned terms.

const SPEAKER_LABEL: String = "DR. NARA"

const BEAT_RUN_START: String = "run_start"
const BEAT_FIRST_STRIKE: String = "first_strike"
const BEAT_FIRST_BIOME: String = "first_biome"
const BEAT_ACT1_COMPLETE: String = "act1_complete"

const ALL_BEATS: Array[String] = [
	BEAT_RUN_START,
	BEAT_FIRST_STRIKE,
	BEAT_FIRST_BIOME,
	BEAT_ACT1_COMPLETE,
]

const MAX_WORDS_PER_BEAT: int = 10

const _LINES: Dictionary[String, String] = {
	BEAT_RUN_START: "Harvest Star Shards to wake this dying world.",
	BEAT_FIRST_STRIKE: "First light hits Earth as the nebula dims.",
	BEAT_FIRST_BIOME: "Bioluminescent life spreads across a changed planet.",
	BEAT_ACT1_COMPLETE: "Earth glows again, yet the nebula fades pale.",
}


static func get_speaker_label() -> String:
	return SPEAKER_LABEL


static func has_beat(beat_id: String) -> bool:
	return _LINES.has(beat_id)


static func get_line(beat_id: String) -> String:
	return str(_LINES.get(beat_id, ""))


static func count_words(text: String) -> int:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return 0
	var count: int = 0
	for token: String in trimmed.split(" ", false):
		if not token.is_empty():
			count += 1
	return count


static func is_single_sentence(text: String) -> bool:
	var trimmed: String = text.strip_edges()
	if trimmed.is_empty():
		return false
	var terminals: int = 0
	for i: int in range(trimmed.length()):
		var ch: String = trimmed.substr(i, 1)
		if ch == "." or ch == "!" or ch == "?":
			terminals += 1
	var last_ch: String = trimmed.substr(trimmed.length() - 1, 1)
	return terminals == 1 and (last_ch == "." or last_ch == "!" or last_ch == "?")


static func validate_all_beats() -> bool:
	if ALL_BEATS.size() != _LINES.size():
		return false
	for beat_id: String in ALL_BEATS:
		if not _LINES.has(beat_id):
			return false
		var line: String = get_line(beat_id)
		if not is_single_sentence(line):
			return false
		var wc: int = count_words(line)
		if wc <= 0 or wc > MAX_WORDS_PER_BEAT:
			return false
	return true
