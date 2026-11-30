## What people say. Each voice has three things to say when the player comes close, and one line each for
## picking up loose money, being given money and being invested in. Data only: Chatter picks from it. These are the town's
## voices; a story adds its own (Chatter.voices).
class_name Lines
extends RefCounted

const NEAR := "near"
const CASH := "cash"
const GIFT := "gift"
const INVEST := "invest"

const VOICES := {
	"person": {
		"near": ["Spare a coin?", "Cold out here...", "Is that a money gun?"],
		"cash": ["Finders keepers!"],
		"gift": ["Bless you, stranger."],
		"invest": ["A partner? Me?"],
	},
	"vendor": {
		"near": ["Stock's coming, I promise.", "Business is business.", "Careful with that thing."],
		"cash": ["Not a bad day."],
		"gift": ["Now we're talking!"],
		"invest": ["A partner! Splendid."],
	},
	"runner": {
		"near": ["Coming through!", "Mind the cart!", "One man's rubbish..."],
		"cash": ["A tip's a tip."],
		"gift": ["For me? Really?"],
		"invest": ["Investing in a runner?"],
	},
}


## Which voice someone has: one of `more` (a story's) if it is named for how they look or what they are, otherwise it goes
## with what they do.
static func voice_of(d: Drone, more := {}) -> String:
	for named in [d.look, d.kind]:
		if more.has(named):
			return named
	return d.kind if VOICES.has(d.kind) else "person"


## The lines this person has for `event`.
static func for_event(d: Drone, event: String, more := {}) -> Array:
	var voice := voice_of(d, more)
	return (more[voice] if more.has(voice) else VOICES[voice])[event]
