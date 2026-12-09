## RUN: speech sound. Stav's babble pick, the letters murmur (game/toys/babble/letters_ungarble).
## Every letter has its own fixed sound, read out quickly; letters of words the journal has
## learned play clear, every other word is a soft murmur (Stav 2026-12-09: gentle by default).
## Danger (Stav 2026-12-09, Heilwald Loophole): the voice drops, drags and growls, menacing but not
## ear-piercing. In the run, danger = the manhunt (placeholder: what counts as danger is Stav's call).
## The sounds come from the toy's own synthesis (not edited), built once and cached.
class_name LettersVoice
extends RefCounted

const RIG := preload("res://toys/babble/_shared/letters_rig.gd")
const CHARS_PER_SEC := 16.0   # the toy's speed
const GLYPHS := "ЖѮŦҨϞΞΨЊЂ§¤ʘФЩ"

static var _bank := {}        # "a@<unknown 0/1>@<danger step>" -> AudioStreamWAV


static func _sound_for(letter: String, unknown: int, step: int) -> AudioStreamWAV:
	var key := "%s@%d@%d" % [letter, unknown, step]
	if not _bank.has(key):
		var synth = RIG.new()   # never added to the tree: used only for its letter synthesis
		var d := float(step) / float(RIG.DANGER_STEPS - 1)
		_bank[key] = synth._to_wav(synth._letter(letter, float(unknown), d))
		synth.free()
	return _bank[key]


## Build the calm bank up front (the danger bank builds on first use).
static func warm(danger := 0.0) -> void:
	var step := danger_step(danger)
	for letter in RIG.PHONEMES:
		for u in 2:
			_sound_for(letter, u, step)


static func danger_step(danger: float) -> int:
	return int(round(clampf(danger, 0.0, 1.0) * (RIG.DANGER_STEPS - 1)))


static func is_letter(c: String) -> bool:
	return RIG.PHONEMES.has(c.to_lower())


## The word (lower case, letters only) that the character at i belongs to.
static func word_at(line: String, i: int) -> String:
	if i < 0 or i >= line.length() or not is_letter(line[i]):
		return ""
	var a := i
	var b := i
	while a > 0 and is_letter(line[a - 1]):
		a -= 1
	while b < line.length() - 1 and is_letter(line[b + 1]):
		b += 1
	return line.substr(a, b - a + 1).to_lower()


## The sound for one character, or null for spaces and punctuation.
static func sound(line: String, i: int, known: Dictionary, danger := 0.0) -> AudioStreamWAV:
	var c := line[i].to_lower()
	if not is_letter(c):
		return null
	return _sound_for(c, 0 if known.has(word_at(line, i)) else 1, danger_step(danger))


## Pitch for one letter, as in the toy: speaker pitch, a small wobble, lower and looser in danger.
static func pitch(base: float, danger: float, rng: RandomNumberGenerator) -> float:
	return base * (1.0 - 0.12 * danger) * (1.0 + rng.randf_range(-0.04, 0.04) + rng.randf_range(-0.15, 0.15) * danger)


## Learned words as written; every other letter swapped for a fixed glyph.
static func garble_text(line: String, known: Dictionary) -> String:
	var out := ""
	for i in line.length():
		var ch := line[i]
		if not is_letter(ch) or known.has(word_at(line, i)):
			out += ch
		else:
			out += GLYPHS[(ch.unicode_at(0) * 7 + i) % GLYPHS.length()]
	return out
