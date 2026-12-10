## The story's quests, as data (how a quest is written: QuestShelf): the tutorial, the letter for the bank and what follows
## it. A new quest is a new entry here; the rules that read it are Quests and QuestController, which name no quest. To the
## words quests are written in, the story adds (`shelve`):
##   cast R          the story's person or thing R is in this town (Cast)
##   sage met        the hero has met Mr. Nobody
class_name QuestBook
extends RefCounted

const LETTER := "letter"
const UPGRADE := "upgrade"
const TUTORIAL := "tutorial"
## The room the bank's lift goes up to: a zone of its own, far off the map.
const LIFT_ZONE := "cast.lift"
## The group whose meals are counted: the helicopter's bankers.
const GUESTS := "banker"
## What a banker says (Chatter).
const GUEST_VOICE := {
	"near": ["Do you know who I am?", "Is this a hostile takeover?", "My helicopter..."],
	"cash": ["Mine. Obviously."],
	"gift": ["Acceptable."],
	"invest": ["Pleasure doing business."],
}
## The needs a town must have seen to before the tutorial is done with its tents (Workers.NEEDS).
const ESSENTIALS := ["hauling", "drink", "food"]
## The checkpoints the game writes by itself the first time the story reaches them (a quest's `chapters` says when), in the order
## of the story, by save slot. Each can be loaded again from the pause menu and the title's Load Game, to try a part again.
const CHAPTERS := {
	"chapter-settling": "Chapter 2: Settling the station district",
	"chapter-letter": "Chapter 3: A letter for the bank",
	"chapter-bank": "Chapter 4: The bank's gate",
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
			"news": "The bankers want a word with you: click any of them.",
			"objective": "The bankers have a letter and want a word: click any of them."},
		"on_accept": ["give letter"],
		"objectives": [
			{"text": "Take tram 11 to the European Central Bank. It waits at the Hauptbahnhof stop, across the road from the square (click its door to board).", "key": "rode_tram", "at": "home " + Scenario.TRAM_QUEST},
			{"text": "The tram has broken down at Börneplatz. Look around: someone is watching you.", "key": "met_sage", "at": "cast sage"},
			{"text": "Talk with Mr. Nobody as long as you like: when you are ready to move on, say farewell, and the tram will be mended.", "key": "repaired", "at": "cast sage"},
			{"text": "The tram is mended and waiting. Get back on (click its door) to carry on to the European Central Bank.", "key": "rode_on", "at": "vehicle " + Scenario.TRAM_QUEST},
			{"text": "This is the stop for the European Central Bank. Cross to the security gate and report to the doorman (click him).", "key": "cleared_gate", "at": "cast doorman"},
			{"text": "The gate is open. Hop on the shuttle just inside (click the cart): it will take you to the main entrance.", "key": "rode_shuttle", "at": "vehicle shuttle"},
			{"text": "Give the letter to the receptionist at the main entrance (click them).", "key": "delivered", "at": "cast receptionist"},
		],
		"talks": [
			{"who": "banker", "when": ["offered letter"], "read": "request", "do": ["accept letter"]},
			{"who": "banker", "when": ["active letter"], "say": "reminder"},
			{"who": "doorman", "when": ["active letter", "done rode_on", "!done cleared_gate", "has letter"], "read": "gate",
				"do": ["set cleared_gate", "news The doorman at the gate lifts the barrier."], "prompt": "show the doorman the letter"},
			{"who": "doorman", "when": ["done cleared_gate"], "say": "gate_reminder"},
			{"who": "doorman", "when": [], "say": "gate_asked"},
			{"who": "receptionist", "when": ["active letter", "done cleared_gate", "has letter", "!done delivered"], "read": "delivery",
				"do": ["take letter", "set delivered", "finish letter", "open taxi",
					"news A taxi now waits on the road by the bank's gate: it will run you out to the farms at Im Bärengarten."],
				"prompt": "give the letter to the receptionist"},
		],
		"rides": [
			{"id": "tram_out", "when": ["active letter", "!done rode_tram"], "vehicle": Scenario.TRAM_QUEST, "to": Scenario.TRAM_BREAKS_AT,
				"flag": "rode_tram", "prompt": "board tram " + Scenario.TRAM, "walk": 3.4, "off": 2.4,
				"says": ["Line " + Scenario.TRAM + " to Fechenheim. The European Central Bank is near the far end. Everyone aboard is a banker.",
					"The tram shudders and dies. The driver opens the doors: \"Technical fault. Everybody out. We are not going anywhere.\""]},
			{"id": "tram_on", "when": ["active letter", "done repaired", "!done rode_on"], "vehicle": Scenario.TRAM_QUEST, "to": Scenario.TRAM_BANK_AT,
				"flag": "rode_on", "prompt": "board tram " + Scenario.TRAM, "walk": 3.4, "off": 2.4,
				"says": ["The tram hums again. On to the European Central Bank. The bankers aboard are checking their watches.",
					Scenario.TRAM_BANK_AT + ". The driver opens the doors: \"European Central Bank. Mind the step, and the interest rates.\""]},
			{"id": "shuttle_first", "when": ["done cleared_gate", "!done rode_shuttle"], "vehicle": "shuttle", "flag": "rode_shuttle",
				"prompt": "hop on the shuttle", "walk": 1.8, "off": 1.6, "says": SHUTTLE_OFF},
			{"id": "shuttle", "when": ["done cleared_gate", "done rode_shuttle"], "vehicle": "shuttle",
				"prompt": "hop on the shuttle", "walk": 1.8, "off": 1.6, "says_by_stop": {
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
			{"text": "Someone upstairs has been expecting you. Talk to the technician (click them).", "key": "met_technician", "at": "cast technician"},
		],
		"watch": [{"when": ["zone " + LIFT_ZONE], "do": ["set rode_lift"]}],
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
			"The bench is in service. Nobody has ruled on what to call what it does, so it does it without a name. Lay yours in the cradle yourself. I shall be looking at this form.",
			"Come back when you have printed something worth the paper: it will know. Mind the lift going down. It has opinions.",
		],
		"technician_again": "The cradle is there. Lay it in yourself. I am looking at a form.",
	},
}

## Gives `w` the story's quests (but for the tutorial: `tutorial`), its speakers, its words and its bankers' voices.
static func shelve(w: World) -> void:
	var shelf := w.quests.book
	for id in BOOK:
		shelf.add(id, BOOK[id])
	shelf.speakers = SPEAKERS
	shelf.derived = DERIVED
	shelf.guests = GUESTS
	shelf.people = func(name: String) -> Variant: return w.cast.get(name)
	shelf.words = {
		"cast": func(name: String) -> bool: return w.cast.get(name) != null,
		"sage": func(_met: String) -> bool: return w.sage != null and w.sage.met,
	}
	w.chatter.voices[GUESTS] = GUEST_VOICE


## The tutorial: a guide to the first market as the hero brings it up, a tent at a time. `who` says who follows a role there
## (the story's own names for them: Scenario.cast). With no gun in hand yet (`with_pickup`), it starts with picking it up.
## Where nothing is in the way its objectives are open together, so the player can mend the stands in any order.
static func tutorial(who: Callable, with_pickup: bool) -> Dictionary:
	var objectives: Array = []
	if with_pickup:
		objectives.append({"key": "gun", "title": "Take the gun", "text": "Pick up the money gun at your feet: look at it and click.",
			"at": "player", "done": ["gun"], "note": "You have the money gun. Hold left click to print money; up close, a click uses things instead."})
	objectives.append_array([
		{"key": "walk", "after": ["gun"] if with_pickup else [], "title": "Meet the tent keeper",
			"text": "Welcome to the station district. It's abandoned: all that is left is a tent city and its keeper, broke, hungry and cold. Walk over to the tent keeper. (Anyone with a gold glow needs your help.)",
			"at": "role tent", "done": ["near tent 10"]},
		# (the town comes a tent at a time, whoever the hero chooses; their stands open objectives of their own as they come)
		{"key": "tent", "after": ["walk"], "title": "Put up tents", "at": "role tent",
			"text": [{"when": ["!who tent"], "text": ""},
				{"when": ["covered hauling", "covered drink", "covered food", "!arrived"], "text": "They are on the way to their tents."},
				{"text": "The town is its tent city: click it and put up a tent (${price} of your cash, to its keeper), choosing who comes to live in it, then where their stand goes.{next} Each comes broke, with their stand wrecked."}],
			"done": ["covered hauling", "covered drink", "covered food", "arrived"],
			"note": "The town has what it can't do without: a cart runner, drink and food. Put up more tents for whoever else you want."},
		{"key": "lemonade", "after": ["walk"], "ready": ["who lemonade"], "title": "Fund the water seller", "at": "role lemonade",
			"text": "Something to drink: the water stand is wrecked. Aim at the seller from a few steps back and hold LEFT CLICK to spray $1 bills. Every dollar you give fills the green bar over a head; fill it, bring in the materials pictured, and their business levels up.",
			"done": ["working lemonade"], "note": "The water stand is running: the fountain's water, poured into cups."},
		{"key": "bakery", "after": ["walk"], "ready": ["who bakery"], "title": "Fund the baker", "at": "role bakery",
			"text": "Something to eat: the baker's stand is wrecked too. Gift about $50 so they can bake.",
			"done": ["working bakery"], "note": "The bakery is running: leftovers from the bins become bread."},
		{"key": "eat", "after": ["lemonade", "bakery"], "title": "Get someone fed", "at": "needy",
			"text": "People need money to buy food. Gift them until someone eats. Bills that miss land in the street: anyone can pick them up, and so can you. Whoever is short of cash takes bottles to the depot.",
			"done": ["sold 3"], "note": "Customers are buying: the money you printed is moving through the town."},
		{"key": "invest", "after": ["bakery"], "title": "Buy a share of the bakery", "at": "role bakery",
			"text": "Aim at the baker and RIGHT CLICK. The contract buys all you can of the bakery for now, just under half of what it is worth, and the money goes to the baker. When it grows a level it is worth ten times as much: invest again. A contract that misses is void.",
			"done": ["stake bakery 0.05"], "note": "You own a share of the bakery: you get that share of everything it sells, forever."},
		{"key": "income", "after": ["invest"], "title": "Earn from your stake",
			"text": "Every sale now pays you a share of the takings, forever. Keep the town fed until your stake has paid you $2.",
			"done": ["income 2"], "note": "Your first income from a stake: the money works for you now."},
		{"key": "bankers", "after": ["walk"], "title": "Feed the bankers", "at": "unfed",
			"text": "Keep the bankers fed ({fed} of {guests} have had a meal): fund the stands and the people who sell, until they eat. Any of them will have a favour to ask, once all have.",
			"done": ["known " + LETTER], "note": "A banker has noticed what you have done for them, and wants a word."},
	])
	objectives.append({"key": "loop", "after": objectives.map(func(o): return o.key), "title": "Explore", "closing": true,
		"text": "That's the loop. Every building in this district is waiting for someone: explore, and spray responsibly."})
	return {"chapters": {"chapter-settling": ["!done walk"]},  # (as it begins)
		"title": "Settling the station district", "guide": true, "town": who, "essentials": ESSENTIALS, "objectives": objectives}
