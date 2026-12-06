## The books there are, and what reading them is worth. Every book is a title of its own and an item of its own ("book_7"),
## so it lies in a bag, a box or a hand like anything else. A person reads each title once, for its shelf's points, and their
## education is the points they have (Drone.education); the levels of it are scaled like everything else, ten times each.
## Only the elementary shelf is stocked: a hundred out-of-copyright titles at POINTS each make the first level. (A shelf for a
## higher level is a list like this one, its points ten times these.)
class_name Shelf
extends RefCounted

const PREFIX := "book_"
const POINTS := 2                      # what an elementary title is worth
const LEVELS := [200, 2000, 20000]     # the points of each level of education
const NAMES := ["elementary", "secondary", "university"]

const TITLES := [
	"Aesop's Fables", "Grimms' Fairy Tales", "Andersen's Fairy Tales", "Alice's Adventures in Wonderland", "Through the Looking-Glass",
	"The Wonderful Wizard of Oz", "The Adventures of Tom Sawyer", "Adventures of Huckleberry Finn", "Treasure Island", "Kidnapped",
	"Robinson Crusoe", "The Swiss Family Robinson", "Little Women", "Little Men", "Black Beauty",
	"Heidi", "Pinocchio", "Peter and Wendy", "The Wind in the Willows", "The Jungle Book",
	"The Second Jungle Book", "Just So Stories", "Kim", "Captains Courageous", "The Secret Garden",
	"A Little Princess", "Little Lord Fauntleroy", "Anne of Green Gables", "Anne of Avonlea", "Rebecca of Sunnybrook Farm",
	"Pollyanna", "The Railway Children", "Five Children and It", "The Phoenix and the Carpet", "The Story of the Treasure Seekers",
	"The Water-Babies", "The Princess and the Goblin", "At the Back of the North Wind", "The Happy Prince", "The Blue Fairy Book",
	"The Red Fairy Book", "English Fairy Tales", "Celtic Fairy Tales", "The Arabian Nights", "Gulliver's Travels",
	"The Adventures of Baron Munchausen", "Don Quixote", "The Pilgrim's Progress", "Ivanhoe", "The Three Musketeers",
	"The Count of Monte Cristo", "The Last of the Mohicans", "The Call of the Wild", "White Fang", "Moby-Dick",
	"Two Years Before the Mast", "Twenty Thousand Leagues Under the Seas", "Around the World in Eighty Days", "Journey to the Centre of the Earth", "The Mysterious Island",
	"The Time Machine", "The War of the Worlds", "Frankenstein", "Dracula", "The Strange Case of Dr Jekyll and Mr Hyde",
	"The Adventures of Sherlock Holmes", "The Hound of the Baskervilles", "The Moonstone", "A Christmas Carol", "Oliver Twist",
	"David Copperfield", "Great Expectations", "Jane Eyre", "Wuthering Heights", "Pride and Prejudice",
	"Sense and Sensibility", "Emma", "Silas Marner", "Les Misérables", "The Hunchback of Notre-Dame",
	"The Prince and the Pauper", "A Connecticut Yankee in King Arthur's Court", "Uncle Tom's Cabin", "The Scarlet Letter", "Tales of Mystery and Imagination",
	"Rip Van Winkle", "The Legend of Sleepy Hollow", "Walden", "Narrative of the Life of Frederick Douglass", "Up from Slavery",
	"The Story of My Life", "The Autobiography of Benjamin Franklin", "Common Sense", "The Art of War", "The Prince",
	"Candide", "Utopia", "The Wealth of Nations", "Extraordinary Popular Delusions", "The Mill on the Floss",
]


static func size() -> int:
	return TITLES.size()


static func id(n: int) -> String:
	return PREFIX + str(n)


static func is_book(item: String) -> bool:
	return item.begins_with(PREFIX)


## Which title (0 up) `item` is.
static func number(item: String) -> int:
	return item.substr(PREFIX.length()).to_int()


static func title(item: String) -> String:
	return TITLES[number(item)]


## What any item is called on screen: a book by its title.
static func shown(item: String) -> String:
	return "\"%s\"" % title(item) if is_book(item) else item.replace("_", " ")


static func points(_item: String) -> int:
	return POINTS


## The level of education `education` points make: 0 for none yet.
static func level(education: int) -> int:
	var n := 0
	while n < LEVELS.size() and education >= LEVELS[n]:
		n += 1
	return n


## The titles in circulation in `zone`: in its boxes, in someone's hand, or read by someone there. Item -> true.
static func library(w: World, zone: String) -> Dictionary:
	var out := {}
	for box in w.zones.boxes_in(zone):
		for item in box.held:
			out[item] = true
	for d in w.zones.drones_in(zone):
		if d.book != "":
			out[d.book] = true
		for item in d.books_read:
			out[item] = true
	return out


## A title for `d` that they haven't read: one not yet in their zone's library while there is one (so it grows by what
## is bought or found), else any. "" if they have read them all. With the world's dice.
static func fresh(w: World, d: Drone) -> String:
	var known := library(w, d.zone)
	var new_ones: Array = []
	var unread: Array = []
	for n in size():
		var item := id(n)
		if item in d.books_read or item == d.book:
			continue
		unread.append(item)
		if not known.has(item):
			new_ones.append(item)
	var from: Array = new_ones if not new_ones.is_empty() else unread
	return "" if from.is_empty() else from[w.random().randi_range(0, from.size() - 1)]
