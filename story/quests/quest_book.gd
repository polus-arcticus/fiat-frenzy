## The quests, as data: when each is offered, what its people say and what saying it does, its objectives in order, the rides it
## puts on, and what happens while it is on. A new quest is a new entry here; the rules that read it are Quests and
## QuestController, which name no quest.
##
## **Conditions** are strings, all of a list must hold, "!" turns one round (Quests.holds):
##   offered Q / active Q / finished Q    a quest's state
##   done F          flag F is set (or what DERIVED says it stands for)
##   has I           the hero carries item I
##   zone Z          the hero is in zone Z
##   cast R          the story's person or thing R is in this town (Cast)
##   sage met        the hero has met Mr. Nobody
##   running G       every business in the town of group G (people by their look) is working
##   fed G           everyone of group G has had a meal since they were hungry
## **Effects** are strings too (Quests.run): accept Q, finish Q, set F, take I, give I, open taxi (the service starts: Taxis),
## news TEXT (a line in the feed).
##
## A quest's parts, all optional but the title and the objectives:
##   offer       {when, giver (a group), titled (what its people are then called), news, objective (the line while it waits)}
##   on_accept   effects
##   objectives  [{key (done when the flag is), text, at: "cast R", "home V" (a vehicle's own stop), "vehicle V" or ""}]
##   talks       [{who (SPEAKERS), when, read: a key of lines the hero reads through, then `do` runs; or say: a key of one line
##                said aloud; prompt: instead of "Q   talk to ..."}]: for a speaker, the first rule that holds, over all quests
##   rides       [{id, when, vehicle, prompt, to (a stop's name; else its next), flag (set on arrival), walk, off,
##                says: [setting off, arriving], or says_by_stop: {stop: [setting off, arriving]}}]
##   watch       [{when, do}]: run each tick while the quest is active
##   on          [{event, when, do}]: run when something happens (Quests.happened)
##   next        {quest, when}: started when this one is finished
##   smoke       {vehicle, when}: it smokes while these hold
##   chapters    {save slot: when}: where a checkpoint is written
class_name QuestBook
extends RefCounted

const LETTER := "letter"
const UPGRADE := "upgrade"
## The checkpoints the game writes by itself the first time the story reaches them (a quest's `chapters` says when), in the order
## of the story, by save slot. Each can be loaded again from the pause menu and the title's Load Game, to try a part again.
const CHAPTERS := {
	"chapter-letter": "Chapter 1: A letter for the bank",
	"chapter-bank": "Chapter 2: The bank's gate",
}
## Flags that are not set by anything: they stand for a condition.
const DERIVED := {"met_sage": "sage met"}
## Who a talk rule can name: what the prompt calls them. A `group` is anyone with that look; the rest are one of the Cast.
const SPEAKERS := {
	"banker": {"called": "the banker", "group": true},
	"doorman": {"called": "the doorman"},
	"receptionist": {"called": "the receptionist"},
	"technician": {"called": "the technician"},
}

const SHUTTLE_OFF := ["The shuttle sets off on its own. \"Please keep your hands inside the vehicle. The Bank is that way.\"",
	"The main entrance. A very large glass door, and a very small receptionist behind it."]

const BOOK := {
	"letter": {
		"title": "A letter for the bank",
		"offer": {"when": ["running banker", "fed banker"], "giver": "banker", "titled": "Banker with a letter",
			"news": "The bankers want a word with you: aim at any of them and press Q.",
			"objective": "The bankers have a letter and want a word: aim at any of them and press Q."},
		"on_accept": ["give letter"],
		"objectives": [
			{"text": "Take tram 11 to the European Central Bank. It waits at the Hauptbahnhof stop, across the road from the square (E at its door to board).", "key": "rode_tram", "at": "home " + Scenario.TRAM_QUEST},
			{"text": "The tram has broken down at Börneplatz. Look around: someone is watching you.", "key": "met_sage", "at": "cast sage"},
			{"text": "Talk with Mr. Nobody as long as you like: when you are ready to move on, say farewell, and the tram will be mended.", "key": "repaired", "at": "cast sage"},
			{"text": "The tram is mended and waiting. Get back on (E at its door) to carry on to the European Central Bank.", "key": "rode_on", "at": "vehicle " + Scenario.TRAM_QUEST},
			{"text": "This is the stop for the European Central Bank. Cross to the security gate and report to the doorman (aim at him and press Q).", "key": "cleared_gate", "at": "cast doorman"},
			{"text": "The gate is open. Hop on the shuttle just inside (E at the cart): it will take you to the main entrance.", "key": "rode_shuttle", "at": "vehicle shuttle"},
			{"text": "Give the letter to the receptionist at the main entrance (aim at them and press Q).", "key": "delivered", "at": "cast receptionist"},
		],
		"talks": [
			{"who": "banker", "when": ["offered letter"], "read": "request", "do": ["accept letter"]},
			{"who": "banker", "when": ["active letter"], "say": "reminder"},
			{"who": "doorman", "when": ["active letter", "done rode_on", "!done cleared_gate", "has letter"], "read": "gate",
				"do": ["set cleared_gate", "news The doorman at the gate lifts the barrier."], "prompt": "Q   show the doorman the letter"},
			{"who": "doorman", "when": ["done cleared_gate"], "say": "gate_reminder"},
			{"who": "doorman", "when": [], "say": "gate_asked"},
			{"who": "receptionist", "when": ["active letter", "done cleared_gate", "has letter", "!done delivered"], "read": "delivery",
				"do": ["take letter", "set delivered", "finish letter", "open taxi",
					"news A taxi now waits on the road by the bank's gate: it will run you out to the farms at Im Bärengarten."],
				"prompt": "Q   give the letter to the receptionist"},
		],
		"rides": [
			{"id": "tram_out", "when": ["active letter", "!done rode_tram"], "vehicle": Scenario.TRAM_QUEST, "to": Scenario.TRAM_BREAKS_AT,
				"flag": "rode_tram", "prompt": "E   board tram " + Scenario.TRAM, "walk": 3.4, "off": 2.4,
				"says": ["Line " + Scenario.TRAM + " to Fechenheim. The European Central Bank is near the far end. Everyone aboard is a banker.",
					"The tram shudders and dies. The driver opens the doors: \"Technical fault. Everybody out. We are not going anywhere.\""]},
			{"id": "tram_on", "when": ["active letter", "done repaired", "!done rode_on"], "vehicle": Scenario.TRAM_QUEST, "to": Scenario.TRAM_BANK_AT,
				"flag": "rode_on", "prompt": "E   board tram " + Scenario.TRAM, "walk": 3.4, "off": 2.4,
				"says": ["The tram hums again. On to the European Central Bank. The bankers aboard are checking their watches.",
					Scenario.TRAM_BANK_AT + ". The driver opens the doors: \"European Central Bank. Mind the step, and the interest rates.\""]},
			{"id": "shuttle_first", "when": ["done cleared_gate", "!done rode_shuttle"], "vehicle": "shuttle", "flag": "rode_shuttle",
				"prompt": "E   hop on the shuttle", "walk": 1.8, "off": 1.6, "says": SHUTTLE_OFF},
			{"id": "shuttle", "when": ["done cleared_gate", "done rode_shuttle"], "vehicle": "shuttle",
				"prompt": "E   hop on the shuttle", "walk": 1.8, "off": 1.6, "says_by_stop": {
					"the gate": ["The shuttle sets off on its own. \"Leaving so soon? The exit is this way.\"", "The gate. The doorman nods you through."],
					"the main entrance": ["The shuttle sets off on its own. \"Please keep your hands inside the vehicle. The Bank is that way.\"",
						"The main entrance. The receptionist looks up, and down again."]}},
		],
		"on": [{"event": "farewell sage", "when": ["active letter", "done rode_tram", "sage met", "!done repaired"],
			"do": ["set repaired", "news Tram " + Scenario.TRAM + " hums back to life, and waits at the stop."]}],
		"next": {"quest": "upgrade", "when": ["cast lift", "cast technician"]},
		"smoke": {"vehicle": Scenario.TRAM_QUEST, "when": ["done rode_tram", "!done repaired"]},
		"chapters": {"chapter-letter": ["active letter", "!done rode_tram"], "chapter-bank": ["active letter", "done rode_on", "!done cleared_gate"]},
		"request": [
			"Listen. My phone is a brick, and so is everyone's: they broke in the crash. Nobody at the European Central Bank knows we are alive.",
			"You, with the gun, have been keeping us fed. Take this letter to them and spell out our predicament: stranded, hungry, and the helicopter is a write-off.",
			"Tram 11 leaves from the Hauptbahnhof stop, across the road. Do hurry. A banker's patience is measured in basis points.",
		],
		"reminder": "The tram, my dear fellow, the tram. Number eleven, across the road.",
		"gate": [
			"Good morning. European Central Bank, visitors' entrance. Nobody walks up to the building: it is three hundred metres of lawn and very good security.",
			"A letter? In your hand? Let me see... a helicopter, a write-off, bankers in a state. Hm. I have seen stranger things come through this gate. Not many.",
			"Now. Procedure says I ask every visitor to declare what they are carrying. I have read the procedure twice, and I have decided that this is a question for a braver doorman.",
			"So: letter, noted. The lawn, lovely today. And whatever else you have there, I haven't seen it, my colleagues haven't seen it, and the cameras have been, ah, very interested in the sky.",
			"I will lift the barrier. The shuttle is waiting just inside: hop on, keep your hands in the vehicle, and it will take you round to the main entrance. The reception desk will take the letter from you there.",
		],
		"gate_reminder": "The shuttle is just inside the gate, there. It drives itself. Sit down, keep your hands inside, and mind the lawn. I say this with great affection: keep the rest where it is, too.",
		"gate_asked": "European Central Bank, visitors' entrance. Do you have business with the Bank? ... I am looking at your face. Only your face. It is a very good face.",
		"delivery": [
			"Hm? A letter? Hand-delivered, in this age? Nobody has done that since the telegraph.",
			"Stranded, hungry, the helicopter a write-off... and fed by a stranger with a very strange gun. I will see that it reaches the right desk. Eventually. We are, after all, a bank.",
			"You may have noticed nobody asked you to check anything at the cloakroom. The cloakroom attendant has gone for a long lunch. It began on Tuesday. He has not said which one.",
			"We have forty-one policies on the creation of money in this building. Not one of them mentions what is on your hip. Forty-one lawyers read them over, and not one wanted to be the person who wrote it down.",
			"Do tell the gentlemen we got their message. Whether we can do anything about it is another matter.",
			"Now. Before you go. A note has come down for you, on a form we do not use, from a floor that is not in our directory. It says: \"Send up the one with the instrument.\" I have not read it twice.",
			"The lift is there, beside the desk. It has one button and nobody here has ever pressed it. Please do. Mind the marble on your way. It is a lovely lobby. We would like it to stay one.",
		],
	},
	"upgrade": {
		"title": "Instrument maintenance",
		"objectives": [
			{"text": "The receptionist has sent you to the lift beside the desk. Step in: it has one button.", "key": "rode_lift", "at": "cast lift"},
			{"text": "Someone upstairs has been expecting you. Talk to the technician (aim and press Q).", "key": "met_technician", "at": "cast technician"},
		],
		"watch": [{"when": ["zone " + Quests.LIFT_ZONE], "do": ["set rode_lift"]}],
		"talks": [
			{"who": "receptionist", "when": ["active upgrade", "!done rode_lift"], "say": "lift_reminder"},
			{"who": "technician", "when": ["!done met_technician"], "read": "technician", "do": ["set met_technician", "finish upgrade"]},
			{"who": "technician", "when": [], "say": "technician_again"},
		],
		"lift_reminder": "The lift, beside the desk. One button. I would not keep it waiting. It has been waiting a very long time.",
		"technician": [
			"Ah. You are early. Or the committee is late. It is hard to say, up here. The clocks are on the committee's budget.",
			"Instrument maintenance, sub-basement of a building that has no sub-basement. We service the things no one will say they own. No forms, no questions, and we do not look up from the bench.",
			"Yours, I take it? Of course it is. No, do not hand it over. They never do. It does not come off, does it? It never has.",
			"The bench is not in service yet. We are waiting on a ruling about what to call what it does, and on someone to sign it who is willing to sign anything with that word on it.",
			"Come back when you have printed something worth the paper. Mind the lift going down. It has opinions.",
		],
		"technician_again": "The bench is still waiting on its ruling. Do not touch it. It will not mind, but I would.",
	},
}

## Quests made elsewhere than here (a test's, or content laid out by a generator later): id -> an entry like BOOK's.
static var _added := {}


static func add(id: String, entry: Dictionary) -> void:
	_added[id] = entry


static func remove(id: String) -> void:
	_added.erase(id)


## Every quest's id, in the order their rules are tried.
static func ids() -> Array:
	return BOOK.keys() + _added.keys()


static func quest(id: String) -> Dictionary:
	return BOOK[id] if BOOK.has(id) else _added.get(id, {})


## Every row of `part` ("talks", "rides", ...) over all quests, each with its quest's id as "quest".
static func rows(part: String) -> Array:
	var out: Array = []
	for id in ids():
		for r in quest(id).get(part, []):
			var row: Dictionary = r.duplicate()
			row["quest"] = id
			out.append(row)
	return out
