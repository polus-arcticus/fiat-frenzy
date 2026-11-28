## What the farms grow, as data: each crop's year, stage by stage, as it really goes, squeezed into a few game days. The farm
## works it (Crop), the farmer's talk and the stand's panel teach it, and the field is drawn by it. Every fact here has its
## source in docs/crops.md: add the source with the fact.
##
## A crop: name; days (game days, seed to seed, if the farmer is prompt); stages, in order. A stage:
##   id, name
##   when     when it really happens
##   share    of the crop's days it lasts (the shares add up to 1)
##   work     seconds of one farmer's work by hand it takes for each plot (0: it only grows); a stage with work isn't over
##            until the work is done. A farm's level makes the work quicker (its ladder's "work")
##   job      the work, in words ("sow"); tool: what the level 2 tractor carries for it
##   compost  compost in the store is used up as this stage ends (and gets more out of the harvest)
##   harvest  the crop comes in as this stage ends
##   look     how the field looks (FieldView)
##   fact     one thing worth knowing, plainly
##   says     what the farmer says about it
class_name Crops
extends RefCounted

static var TABLE := {
	"grain": {"name": "Winter wheat", "days": 3.0,
		"note": "A real wheat year is about ten months. Here it is three days.",
		"stages": [
			{"id": "sow", "name": "Sowing", "when": "mid-September to early November", "share": 0.08, "work": 40.0, "job": "sow the seed", "tool": "drill", "look": "soil",
				"fact": "In Germany winter wheat goes into the ground in autumn, between mid-September and early November.",
				"says": "Seed goes in before the winter. People expect wheat to be sown in spring, and some is, but this is winter wheat."},
			{"id": "tiller", "name": "Sprouting and tillering", "when": "autumn", "share": 0.14, "look": "shoots",
				"fact": "Each seedling puts out side shoots, called tillers. Each good tiller can carry its own ear later.",
				"says": "One seed, several stems. We call the side shoots tillers."},
			{"id": "winter", "name": "Winter rest", "when": "December to February", "share": 0.22, "look": "winter",
				"fact": "Winter wheat needs weeks of cold, a few degrees above freezing, before it will flower. This is vernalisation.",
				"says": "It sits in the cold and does nothing you can see. Without those weeks it would grow leaves and never an ear."},
			{"id": "stem", "name": "Stems rise", "when": "spring", "share": 0.16, "work": 20.0, "job": "feed the crop", "tool": "spreader", "compost": true, "look": "stems",
				"fact": "As the stems start to rise, farmers give the crop nitrogen. It is when the plant most needs food and water.",
				"says": "Now it wants feeding. Compost from the town's scraps does it good, if the runners bring any."},
			{"id": "flower", "name": "Heading and flowering", "when": "late spring and early summer", "share": 0.14, "look": "heads",
				"fact": "Wheat pollinates itself, mostly before you can see anything. An ear finishes flowering in about five days.",
				"says": "Ears are out. No bees needed: each little floret sees to itself."},
			{"id": "ripen", "name": "Ripening", "when": "summer", "share": 0.18, "look": "gold",
				"fact": "The grains fill with a milky juice that thickens to dough and then turns hard.",
				"says": "Squeeze a grain. Milk first, then dough, then you can't dent it with your thumbnail. That's when."},
			{"id": "harvest", "name": "Harvest", "when": "late July to early August", "share": 0.08, "work": 60.0, "job": "bring in the harvest", "tool": "head", "harvest": true, "look": "gold",
				"fact": "To keep in store, wheat has to be dry: about 14% water or less, 12% for over a year. Wetter grain is dried first.",
				"says": "Dry and hard: cut it now. A good German field gives seven or eight tonnes a hectare."},
		]},
	"cotton": {"name": "Cotton (glasshouse trial)", "days": 2.0,
		"note": "Real cotton takes 130 to 160 warm days. Here it is two. It needs a long hot summer: in the EU it is grown in Greece, Spain and Bulgaria, so here it is a trial under glass.",
		"stages": [
			{"id": "sow", "name": "Sowing", "when": "spring, into warm soil", "share": 0.08, "work": 40.0, "job": "sow the seed", "tool": "drill", "look": "soil",
				"fact": "Cotton seed wants soil of at least 15 to 18 °C. Cold ground damages it badly.",
				"says": "Feel that. Under glass the soil is warm enough. Outside here it would sulk in the ground."},
			{"id": "emerge", "name": "Seedlings", "when": "about 4 to 9 days after sowing, onward", "share": 0.15, "look": "shoots",
				"fact": "Seedlings come up within about four to nine days when it is warm.",
				"says": "Up already. Warm soil, quick start."},
			{"id": "square", "name": "Squares", "when": "from about day 46", "share": 0.17, "look": "squares",
				"fact": "The first flower buds are called squares, for the three leafy bracts that box each one in.",
				"says": "Those little boxed buds are squares. Every one is a boll if it holds on."},
			{"id": "flower", "name": "Flowering", "when": "from about day 67, for four to six weeks", "share": 0.22, "work": 20.0, "job": "tend the plants", "tool": "spreader", "compost": true, "look": "flowers",
				"fact": "A cotton flower opens white, is pollinated that day, and turns pink the next. Each pollinated flower can make a boll.",
				"says": "White today, pink tomorrow. Pink ones are spoken for."},
			{"id": "boll", "name": "Bolls opening", "when": "first open boll about day 112", "share": 0.28, "look": "bolls",
				"fact": "A boll takes about seven or eight weeks from flower to bursting open on its white fibre.",
				"says": "Seven weeks in the making, and then it splits and there's your wool, on a bush."},
			{"id": "pick", "name": "Picking", "when": "about day 153", "share": 0.10, "work": 60.0, "job": "pick the cotton", "tool": "head", "harvest": true, "look": "bolls",
				"fact": "A gin then parts the fibre, called lint, from the seed. There is more seed than lint, and it is pressed for oil and cattle feed.",
				"says": "Picked cotton is mostly seed by weight. The gin takes it out; the seed goes for oil and feed, not to be eaten raw."},
		]},
}


static func has(item: String) -> bool:
	return TABLE.has(item)


## The crop that gives `item`.
static func of(item: String) -> Dictionary:
	return TABLE[item]


## How long one round of `item` takes, in seconds, if nobody keeps it waiting.
static func seconds(item: String) -> float:
	return float(TABLE[item].days) * Clock.DAY_SECONDS
