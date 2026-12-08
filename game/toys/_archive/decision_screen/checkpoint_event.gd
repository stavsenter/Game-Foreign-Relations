## Shared test content for the decision-screen toys: one checkpoint, many ways to fail.
## Not final writing. Glyph words stand in for the invented language.
extends RefCounted

const WORD := "⟟⌇⏃"  # "papers"

const NODES := {
	"start": {
		"still": 11,
		"text": "A barrier made from a hospital bed frame. The soldier behind it can't be older than nineteen. He holds out his hand and says [b]⟟⌇⏃[/b].\n\nHe is not asking.",
		"timer": 7.0, "silence": "silence",
		"choices": [
			{"text": "Hand him your passport.", "to": "passport", "susp": 10, "mins": 5},
			{"text": "Hand him the itinerary with the Ministry stamp.", "tag": "Word", "needs": "word_papers",
				"lead": "lead_papers", "hint": "There's a word for what he wants. I don't know it yet.", "to": "through", "mins": 3},
			{"text": "Hold out the cigarettes.", "tag": "Item", "needs": "item_cigs", "to": "cigs", "susp": 5, "mins": 2},
			{"text": "Lower your eyes and wait.", "tag": "Rule", "needs": "rule_eyes",
				"lead": "lead_eyes", "hint": "Something about how they look at you here. I can't place it.", "to": "eyes", "mins": 10},
			{"text": "Say, loudly and clearly, \"I am a journalist.\"", "to": "journalist", "susp": 35},
			{"text": "Run.", "to_hurt": "run_hurt", "to": "run"},
		]},
	"passport": {
		"still": 12,
		"text": "He reads it upside down for a long time. Then he laughs, shows it to someone you can't see, and puts it in his own pocket.",
		"choices": [
			{"text": "Ask for it back.", "to": "ask_back", "susp": 20},
			{"text": "Walk on without it.", "to": "through_nopass", "mins": 5},
		]},
	"ask_back": {"still": 13, "end": "sentence",
		"text": "You hold out your hand, the way he did. The barrier opens, but not for you.",
		"lesson": "Learned: you don't ask for things back here."},
	"through": {"still": 14, "end": "pass",
		"text": "He squints at the stamp, then at you, then at the stamp. He lifts the bed frame.",
		"lesson": "Word confirmed: ⟟⌇⏃ = papers. The stamp matters more than the face."},
	"through_nopass": {"still": 14, "end": "pass",
		"text": "Nobody stops you. That's somehow worse. Your passport is now a citizen of this country.",
		"lesson": "Learned: the passport is a coin they keep."},
	"cigs": {"still": 15, "end": "pass",
		"text": "He takes the pack. Then he takes the second pack, the one you didn't offer. The bed frame lifts.",
		"lesson": "Learned: soldiers take cigarettes. All of them."},
	"eyes": {"still": 16, "end": "pass",
		"text": "You study his boots. One is held together with wire. Eventually he gets bored of you, which is the best thing anyone here can feel about you.",
		"lesson": "Rule kept: never meet a soldier's eyes."},
	"journalist": {"still": 17, "end": "sentence",
		"text": "He doesn't understand the words. He understands the tone. He blows a whistle, and three more whistles answer.",
		"lesson": "Learned: speaking English loudly is a confession."},
	"run": {"still": 18, "end": "death",
		"text": "You are faster than you thought. The bullet is faster than that.",
		"lesson": "Learned: don't run from a checkpoint. Not on two good legs, not ever."},
	"run_hurt": {"still": 18, "end": "death",
		"text": "You make four steps. Your arm makes three.",
		"lesson": "Learned: don't run with a broken arm. Or at all."},
	"silence": {"still": 19, "end": "sentence",
		"text": "You say nothing. He says [b]⟟⌇⏃[/b] once more, slower, as if to a child. Then he stops asking.",
		"lesson": "Learned: silence is an answer here, and it's the wrong one."},
}

const KNOWLEDGE := [
	["word_papers", "Word: ⟟⌇⏃ = papers"],
	["lead_papers", "Lead: a word I don't know yet"],
	["rule_eyes", "Rule: never meet a soldier's eyes"],
	["lead_eyes", "Lead: something about eyes"],
	["item_cigs", "Item: cigarettes"],
	["hurt", "Body: Hurt (broken arm)"],
]

## Returns [{c, state}] where state is "open", "locked_hint" or hidden (not returned).
static func visible_choices(node: Dictionary, know: Dictionary) -> Array:
	var out := []
	for c in node.get("choices", []):
		if not c.has("needs") or know.get(c.needs, false):
			out.append({"c": c, "state": "open"})
		elif c.has("lead") and know.get(c.lead, false):
			out.append({"c": c, "state": "locked_hint"})
	return out

static func target(c: Dictionary, know: Dictionary) -> String:
	if know.get("hurt", false) and c.has("to_hurt"):
		return c.to_hurt
	return c.to

static func choice_label(c: Dictionary, state: String) -> String:
	if state == "locked_hint":
		return "[ … ] " + c.hint
	var tag: String = c.get("tag", "")
	return ("[%s] " % tag if tag != "" else "") + c.text

const END_TITLE := {"pass": "THROUGH", "sentence": "SENTENCED", "death": "DEAD"}
