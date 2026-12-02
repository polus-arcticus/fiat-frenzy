## People's names: a first name and a surname each, of the kinds you hear in Frankfurt's station district, picked by the person's
## uid (so the same person has the same name every run, on every machine, in every save, and naming nobody rolls the world's
## dice). About two and a half thousand pairs, so two neighbours rarely share one.
class_name Names
extends RefCounted

const FIRST := ["Aylin", "Bruno", "Chiara", "Dimitri", "Elif", "Finn", "Greta", "Hamza", "Ilse", "Jonas", "Kemal", "Lotte",
	"Milan", "Nora", "Olek", "Paula", "Rafa", "Sven", "Tamar", "Ugo", "Vera", "Wim", "Yusuf", "Zora", "Anja", "Bilal", "Carla",
	"Deniz", "Emre", "Frieda", "Goran", "Hanna", "Ivo", "Jana", "Kofi", "Lena", "Mehmet", "Nadia", "Oskar", "Petra", "Rania",
	"Stefan", "Tülay", "Uwe", "Valentina", "Walter", "Ximena", "Yara"]
const LAST := ["Demir", "Schneider", "Kowalski", "Rossi", "Yılmaz", "Becker", "Novak", "Hoffmann", "Popescu", "Wagner", "Kaya",
	"Fischer", "Petrović", "Schulz", "Nowak", "Weber", "Özdemir", "Meyer", "Horvat", "Richter", "Costa", "Klein", "Mensah",
	"Wolf", "Ivanova", "Schäfer", "Haddad", "Koch", "Bauer", "Şahin", "Lange", "Marino", "Krüger", "Dimitrova", "Braun",
	"Okafor", "Zimmermann", "Celik", "Hartmann", "Ferreira", "Schmitt", "Jovanović", "Werner", "Aydın", "Krause", "Nguyen",
	"Vogel", "Santos"]


## Surnames that began as a trade, from the languages that write in Latin letters: trade -> [surname, what it was]. (A lemonade
## seller's are brewers', nobody's name meaning lemonade; a camp keeper's carpenters' and wheelwrights'.)
## Looked up 2026-11-30 in surname dictionaries by web search: each name was named with that meaning in the results, searched,
## not each page read in full. Meanings are cut to one line, though many names have other origins too (Wagner: carter or
## cartwright; Becker was also a maker of bricks). Left out as unconfirmed: Woźniak (also a beadle), Spanish and Portuguese
## bakers (Panadero, Padeiro), Italian and Spanish farmers, innkeepers beyond German, Dutch and English. Sources:
##   https://en.geneanet.org/surnames/Fornaro  https://surnames.behindthename.com/names/description/occupational
##   https://www.familysearch.org/en/blog/what-is-a-wright  https://en.wikipedia.org/wiki/Krawiec
##   https://en.wikipedia.org/wiki/Carpenter_(surname)  https://en.wikipedia.org/wiki/Arzt  https://en.wiktionary.com/wiki/Wirt
##   https://www.ancestry.com/first-name-meaning/fuhrmann  https://www.ancestry.com.au/first-name-meaning/szabo
##   https://discover.23andme.com/last-name/Piekarz
const TRADES := {
	"bakery": [["Becker", "German: baker"], ["Bakker", "Dutch: baker"], ["Boulanger", "French: baker, who shaped the dough into balls"],
		["Fournier", "French: baker, from the old word for an oven"], ["Fornaro", "Italian: baker, from the Latin for an oven"],
		["Piekarz", "Polish: baker"], ["Pék", "Hungarian: baker"], ["Pekař", "Czech: baker"]],
	"water_stand": [["Brewer", "English: brewer"], ["Brouwer", "Dutch: brewer"], ["Brasseur", "French: brewer"],
		["Cambier", "French: brewer, from an old word"], ["Piwowarczyk", "Polish: the brewer's apprentice"]],
	"runner": [["Carter", "English: carter"], ["Fuhrmann", "German: carter, driver of a wagon"], ["Carretero", "Spanish: carter"],
		["Carraro", "Italian: driver of a cart"], ["Furman", "Polish: carter"], ["Woźnik", "Polish: carter"]],
	"thrift_stall": [["Taylor", "English: tailor, from the French for a cutter"], ["Schneider", "German: tailor, a cutter"], ["Sarto", "Italian: tailor"],
		["Sastre", "Spanish: tailor"], ["Krawiec", "Polish: tailor"], ["Szabó", "Hungarian: tailor, who cuts to size"], ["Croitoru", "Romanian: the tailor"]],
	"scrap_camp": [["Zimmermann", "German: carpenter"], ["Timmerman", "Dutch: carpenter"], ["Charpentier", "French: carpenter"],
		["Carpintero", "Spanish: carpenter"], ["Ács", "Hungarian: carpenter"], ["Kerekes", "Hungarian: wheelwright"],
		["Kołodziej", "Polish: wheelwright"], ["Wagner", "German: carter or cartwright"]],
	"electronics_bench": [["Tinker", "English: a mender of pots and pans"], ["Schmidt", "German: smith"], ["Kovács", "Hungarian: smith"],
		["Ferrari", "Italian: smith"], ["Herrero", "Spanish: smith"], ["Kowalski", "Polish: smith"]],
	"tent": [["Wirth", "German: innkeeper, host"], ["de Weerd", "Dutch: innkeeper"], ["Host", "English: innkeeper, host"]],
	"farmer": [["Bauer", "German: farmer"], ["de Boer", "Dutch: farmer"], ["Farmer", "English: one who rented land to work it"],
		["Kmiecik", "Polish: from the word for a peasant farmer"]],
	"first_aid": [["Arzt", "German: physician"], ["Dokter", "Dutch: doctor"], ["Leach", "English: physician, an old word"], ["Barbieri", "Italian: barber-surgeon"]],
	"bottle_depot": [["Kaufmann", "German: merchant"], ["Koopman", "Dutch: merchant"], ["Kupiec", "Polish: merchant"],
		["Merchant", "English: merchant"], ["Merchán", "Spanish: merchant, dealer"]],
}
const TRADE_SHARE := 2  # one in this many of a trade carries a name of it


## The name of whoever has uid `uid`; with `trade` (Workers' roles, or "tent"), one in TRADE_SHARE of them is called after it.
static func of(uid: String, trade := "") -> String:
	var n := _mix(uid)
	var family := surname(uid)
	if TRADES.has(trade) and (n / 11) % TRADE_SHARE == 0:
		var of_it: Array = TRADES[trade]
		family = of_it[(n / 97) % of_it.size()][0]
	return "%s %s" % [FIRST[n % FIRST.size()], family]


## What the surname of `full` once meant, if it began as a trade ("" if we don't say).
static func meaning(full: String) -> String:
	for trade in TRADES:
		for entry in TRADES[trade]:
			if full.ends_with(" " + entry[0]):
				return "%s is %s." % [entry[0], str(entry[1]).replace(": ", " for ")]
	return ""


## Just their surname (for someone the story has given a first name).
static func surname(uid: String) -> String:
	return LAST[(_mix(uid) / FIRST.size()) % LAST.size()]


## A number from the uid that changes all over when one character does (uids differ only in their last digits, and a plain
## string hash moved the surname by nothing: a whole tile were Ivanovas).
static func _mix(uid: String) -> int:
	return uid.md5_text().substr(0, 8).hex_to_int()
