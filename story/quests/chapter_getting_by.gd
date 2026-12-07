## Chapter 1, Getting by: the hero begins from nothing, up Kaiserstraße, and learns the economy with their hands, one shop at a
## time and the most important first: haul water to the water seller and drink at the tap, carry leftovers to the baker one
## street down and buy a loaf with the pay, hand bottles in at the depot a block on and clothe themselves at the tailor's after it, then walk to the tent city. It is written as QuestShelf says and
## added where the story's tutorial goes (StoryBoot). Its steps open one after another (`after`), so the player sees one thing to
## do. (Later steps: a lesson for each building, then the crash, which is chapter 2's beginning.)
##
## Words it adds to the shelf's conditions (`words`): drank, banked N (bottles handed in), hauled ITEM N (units the hero has
## delivered to a stand by hand: Drone.hauled), bought ITEM N (units bought at a stand: Drone.bought).
class_name ChapterGettingBy
extends RefCounted

const CASH := 0.0
## What the hero wakes with: a heel of bread and a bottle of water.
const KIT := {"bread": 1, "bottled_water": 1}


## The conditions the lessons are written in, for the world `w`.
static func words(w: World) -> Dictionary:
	return {
		"drank": func(_a: String) -> bool: return w.foraging != null and w.foraging.drinks > 0,
		"banked": func(n: String) -> bool: return w.foraging != null and w.foraging.banked >= int(n),
		"hauled": func(a: String) -> bool:
			var parts := a.split(" ")
			return w.player != null and int(w.player.hauled.get(parts[0], 0)) >= int(parts[1]),
		"bought": func(a: String) -> bool:
			var parts := a.split(" ")
			return w.player != null and int(w.player.bought.get(parts[0], 0)) >= int(parts[1]),
	}


## The guide. `who`: who follows a role in the town (the story's cast), as the tutorial's.
static func entry(who: Callable) -> Dictionary:
	var objectives: Array = [
		{"key": "water", "title": "Water for the water seller", "at": "role lemonade",
			"text": "You wake on Kaiserstraße with a heel of bread, a bottle of water, no money and nothing else. Tab opens your bag. Look at the fountain by the water stall down the street, close up, and click: it opens like a chest, then click the water to take a handful. Behind the stall stands a barrel marked UNFILTERED WATER: click it, then click the water in your bag to pour it in. The seller boils it for you to watch, and pays you a fee for the carrying. Warm yourself at the barrel fire when you are cold.",
			"done": ["hauled water 10"], "note": "That is hauling: you carry what a stand needs, and are paid for the carrying."},
		{"key": "tap", "after": ["water"], "title": "Drink at the tap", "at": "",
			"text": "The tap is free for you too: click it and press Drink. Your thirst bar empties in minutes; the tap fills it again.",
			"done": ["drank"], "note": "Water costs nothing but the walk."},
		{"key": "bread", "after": ["tap"], "title": "Organics for the baker", "at": "role bakery",
			"text": "A baker has set up one street down, with a cold oven. Cross over, click the organics bin beside the stall and take the leftovers. Then click the crate marked LEFTOVERS, on the left of the stall, and pour them in.",
			"done": ["hauled leftovers 10"], "note": "The oven is lit, because of you."},
		{"key": "loaf", "after": ["bread"], "title": "Buy a loaf", "at": "role bakery",
			"text": "Loaves come out into the cabinet on the right of the stall. Click it and buy one with what you earned, then right-click it in your bag when you are hungry.",
			"done": ["bought bread 1"], "note": "You carried what went in, and bought what came out: that is the whole of it."},
		{"key": "bottles", "after": ["loaf"], "title": "Bottles for deposit", "at": "role street_depot",
			"text": "People throw away things that are worth money. One street further down stands a bottle depot. Open the recycling bin beside it, click the bottles to take them, then click the depot to hand them in: a dollar each.",
			"done": ["banked 10"], "note": "Real money, for rubbish: that is how a hauler eats."},
		{"key": "scrap", "after": ["bottles"], "title": "Scrap for the tailor", "at": "role thrift",
			"text": "One street further down a tailor stitches old coats out of scrap, and has none to stitch. Take the scrap from the garbage bin beside the stall and pour it into the crate marked SCRAP.",
			"done": ["hauled scrap 10"], "note": "The needle is going: a coat takes a couple of minutes."},
		{"key": "coat", "after": ["scrap"], "title": "A coat for the cold", "at": "role thrift",
			"text": "There is a coat in the cabinet on the right already. Buy it with your bottle money: you put it straight on, and the cold takes longer to get to you.",
			"done": ["bought old_coat 1"], "note": "Warmer. What you carry for the town comes back to you."},
		{"key": "walk", "after": ["coat"], "title": "The tent city", "at": "role tent",
			"text": "More stands would run if someone carried for them. Follow the fires down the street to the station forecourt, where the tent city is.",
			"done": ["near tent 40"], "note": "The tent city: the people here are broke, but their stands could run again."},
	]
	objectives.append({"key": "loop", "after": objectives.map(func(o): return o.key), "title": "More to haul", "closing": true,
		"text": "Every stand in the tent city wants something carried. (The rest of the lessons are still being written.)"})
	return {"title": StoryChapters.TITLES[StoryChapters.GETTING_BY], "guide": true, "town": who, "objectives": objectives}
