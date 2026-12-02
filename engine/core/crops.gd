## What the farms grow, as data: each crop's year, stage by stage, as it really goes, squeezed into a few game days. The farm
## works it (Crop), the farmer's talk and the stand's panel teach it, and the field is drawn by it.
##
## **A fact goes in only with its source here.** What the farmer says may be put loosely, but states nothing these don't back.
## What the game bends: a real wheat year (about ten months) is 3 game days, cotton's (130 to 160 warm days) and a strawberry
## bed's 2; a stage is a fixed share of the year, whatever the weather; a plot (1,000 m²) gives 15 grain, 10 cotton or 10 fruit;
## German allotments, mostly vegetables and flowers, grow wheat here (a town's own bread); a new farm opens with last year's
## crop on half its shelf. Glasshouses grow strawberries (OsmFarms.crop_of), as much of Germany's early crop is grown under
## cover; cotton only where the map tags a field as cotton (it wants a long hot summer, which Germany hasn't).
## Not sourced, so not said anywhere: sowing depth, frost-free day counts, when cotton is sown round the Mediterranean, what
## colour a strawberry goes while it ripens, which varieties, how much compost a strawberry bed wants.
##
## Winter wheat:
## - sown mid-September to early November, harvested late July to early August in Germany, about 7 to 8 t/ha:
##   https://pmc.ncbi.nlm.nih.gov/articles/PMC5861073
## - tillering starts in autumn and finishes in spring, ears come on tillers:
##   https://ahdb.org.uk/knowledge-library/key-development-phases-and-growth-stages-in-wheat
##   https://cals.cornell.edu/field-crops/small-grains/growth-stages
## - vernalisation, weeks at 0 to 3 °C (35 to 60 days) before it will flower:
##   https://www.canr.msu.edu/resources/winter-wheat-staging-and-management-guide (and AHDB, above)
## - nitrogen in spring as stems rise; water demand highest through stem growth, heading and grain fill: Michigan State, above
## - self-pollinates (about 96% of florets), an ear flowers in about five days:
##   https://extension.arizona.edu/publication/wheat-development-stages
##   https://extension.umn.edu/agriculture/crop-production/small-grains/spring-wheat-growth-and-development-guide
## - grain goes milk, dough, hard: https://www.fao.org/4/X8234E/x8234e05.htm (and Minnesota, above)
## - grain has to be dry to keep:
##   https://extension.entm.purdue.edu/newsletters/pestandcrop/article/grain-post-harvest-management-strategies-for-the-fall
##   https://extension.umn.edu/small-grains-harvest-and-storage/storing-wheat-and-barley
##
## Cotton:
## - emergence 4 to 9 days after sowing, first square about day 46, flower 67, open boll 112, harvest 153; flowering four to
##   six weeks: https://extension.missouri.edu/publications/g4268
## - sowing wants soil of at least about 15.5 °C, better over 18; below 13 °C seed is badly damaged:
##   https://www.cropscience.bayer.us/articles/dad/optimum-cotton-planting-conditions-and-seed-placement
## - a flower opens white, is pollinated that day, pink the next; mostly self-pollinated; 50 to 60 days from pink to open boll:
##   https://edis.ifas.ufl.edu/publication/ag235  https://labs.plb.ucdavis.edu/rost/cotton/reproduction/frdevel.html
## - a square is the flower bud, boxed by three bracts: https://labs.plb.ucdavis.edu/rost/cotton/Reproduction/fanat.html
## - ginning parts lint from seed, more seed than lint by weight; seed gives oil and cattle feed; raw seed carries toxic
##   gossypol: https://www.britannica.com/topic/cottonseed  https://en.wikipedia.org/wiki/Cottonseed
## - grown in the EU in Greece, Spain and Bulgaria:
##   https://agriculture.ec.europa.eu/farming/crop-productions-and-plant-based-products/cotton_en
##
## Strawberries:
## - planted in March or early April as the soil warms (Maryland), March or April (Illinois), April and early May (Penn State):
##   https://extension.umd.edu/resource/growing-selecting-planting-and-training-strawberries
##   https://extension.illinois.edu/small-fruits/growing-strawberries  https://extension.psu.edu/growing-strawberries
## - within four to five weeks a mother plant puts out runners and new daughter plants (Illinois, above); runners root where
##   their nodes touch the soil (Maryland, above)
## - poor pollination gives small, misshapen fruit, and growers bring bees in at 10% bloom:
##   https://content.ces.ncsu.edu/poor-pollination
## - berries are ripe about 28 to 30 days after full bloom (Penn State, above), ripening starts about five weeks after bloom
##   (Maryland, above); harvest lasts about three weeks (Maryland, above)
## - a strawberry does not ripen once it is picked, so it is picked ripe, and is best kept in the fridge:
##   https://botanic-garden.bristol.ac.uk/?p=103
## - grown in protected cultivation and tunnels in Germany, harvest from about mid April in the south, the main season April to
##   July: https://www.freshplaza.com/europe/article/9616223/early-kick-off-for-the-strawberry-season/
##
## A crop: name; days (game days, seed to seed, if the farmer is prompt); stages, in order. A stage:
##   id, name
##   when     when it really happens
##   share    of the crop's days it lasts (the shares add up to 1)
##   work     seconds of one farmer's work by hand it takes for each plot (0: it only grows); a stage with work isn't over
##            until the work is done. A farm's level makes the work quicker (its ladder's "work")
##   job      the work, in words ("sow"); tool: what the level 2 tractor carries for it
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
			{"id": "stem", "name": "Stems rise", "when": "spring", "share": 0.16, "work": 20.0, "job": "feed the crop", "tool": "spreader", "look": "stems",
				"fact": "As the stems start to rise, farmers give the crop nitrogen. It is when the plant most needs food and water.",
				"says": "Now it wants feeding. Compost from the town's scraps does it good, if the runners bring any."},
			{"id": "flower", "name": "Heading and flowering", "when": "late spring and early summer", "share": 0.14, "look": "heads",
				"fact": "Wheat pollinates itself, mostly before you can see anything. An ear finishes flowering in about five days.",
				"says": "Ears are out. No bees needed: each little floret sees to itself."},
			{"id": "ripen", "name": "Ripening", "when": "summer", "share": 0.18, "look": "gold",
				"fact": "The grains fill with a milky juice that thickens to dough and then turns hard.",
				"says": "Squeeze a grain. Milk first, then dough, then you can't dent it with your thumbnail. That's when."},
			{"id": "harvest", "name": "Harvest", "when": "late July to early August", "share": 0.08, "work": 60.0, "job": "bring in the harvest", "tool": "head", "harvest": true, "look": "gold",
				"fact": "The grain has to be dry to keep in store.",
				"says": "Dry and hard: cut it now. A good German field gives seven or eight tonnes a hectare."},
		]},
	"fruit": {"name": "Strawberries", "days": 2.0,
		"note": "A real strawberry bed takes months to come to fruit. Here it is two days. Much of Germany's early crop is grown under glass or in tunnels, and so is a glasshouse's here.",
		"stages": [
			{"id": "sow", "name": "Planting", "when": "March or April, as the soil warms", "share": 0.10, "work": 40.0, "job": "plant the runners", "tool": "drill", "look": "soil",
				"fact": "Strawberries go in in spring, in March or April, once the soil starts to warm.",
				"says": "In they go in the spring, as soon as the ground will take them."},
			{"id": "runners", "name": "Runners", "when": "the first four to five weeks", "share": 0.22, "look": "shoots",
				"fact": "Within four to five weeks a mother plant sends out runners, and each roots a new daughter plant where it touches the soil.",
				"says": "The mother plant throws out runners. Each one roots a daughter wherever it lands."},
			{"id": "bloom", "name": "Flowering", "when": "spring", "share": 0.16, "work": 20.0, "job": "tend the plants", "tool": "spreader", "look": "flowers",
				"fact": "A flower that is poorly pollinated gives a small, misshapen berry. Growers bring bees in when a tenth of the flowers are open.",
				"says": "Flowers out. Bees do the rest. Without them you get small, lopsided berries."},
			{"id": "ripen", "name": "Berries ripen", "when": "about four to five weeks after bloom", "share": 0.30, "look": "berries",
				"fact": "Berries are ripe about four to five weeks after the flowers open.",
				"says": "A month from flower to fruit. All you can do is wait."},
			{"id": "pick", "name": "Picking", "when": "under glass from about mid April in the south; the main season runs April to July", "share": 0.22, "work": 60.0, "job": "pick the berries", "tool": "head", "harvest": true, "look": "berries",
				"fact": "A strawberry does not ripen any more once it is picked, so it is picked ripe, and keeps best in the fridge. Picking goes on for about three weeks.",
				"says": "Pick them ripe: they won't ripen in the basket. And keep them cool."},
		]},
	"cotton": {"name": "Cotton (glasshouse trial)", "days": 2.0,
		"note": "Real cotton takes 130 to 160 warm days. Here it is two. It needs a long hot summer: in the EU it is grown in Greece, Spain and Bulgaria, so where it is grown here it is a trial under glass.",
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
			{"id": "flower", "name": "Flowering", "when": "from about day 67, for four to six weeks", "share": 0.22, "work": 20.0, "job": "tend the plants", "tool": "spreader", "look": "flowers",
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
