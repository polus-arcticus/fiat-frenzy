## The money gun's upgrade tree: three branches, each a ladder of nodes, the first of each owned from the start (today's gun).
##
## **The guns**, one to a bill, each printing ten times the money a second of the one before (bill x shots a second x bills a
## shot), so that the gun for a level fills it in about 8 s ($6 a second for the $50, $60 for the $500...). A gun is **earned** by
## money given away (Ledger.given: $200, then ten times each) and then **fitted** at the bench of a bank's upgrade room (`fit`).
## Those owned are flipped between with the wheel (`cycle`); `held` is the one in hand.
##
## The other branches are unlocked by the story (`unlock`, for quests to call: none do yet). A node that is not `live` has no
## behaviour yet: it can be shown and owned, but changes nothing, and a gun that is not live can't be earned (no business is
## big enough to want it).
class_name GunTree
extends RefCounted

const BRANCHES := ["guns", "ammo", "finance"]
const BRANCH_NAMES := {"guns": "Guns", "ammo": "Ammo", "finance": "Finance"}
## Each node: id, branch, name, what it does, the value the gun reads, and whether it works yet. In order up its branch. A gun
## also has: bill (what a note is worth), rate (shots a second), bills (notes a shot), pellets (how many wads a shot is thrown
## as), spread (radians), size (of its notes and its barrel), earn (dollars given away that earn it).
const NODES := [
	{"id": "gun_pistol", "branch": "guns", "name": "Pistol", "effect": "$1 notes, 6 a second.", "live": true,
		"bill": 1.0, "rate": 6.0, "bills": 1, "pellets": 1, "spread": 0.03, "size": 1.0, "earn": 0.0},
	{"id": "gun_smg", "branch": "guns", "name": "Submachine gun", "effect": "$5 notes, 12 a second.", "live": true,
		"bill": 5.0, "rate": 12.0, "bills": 1, "pellets": 1, "spread": 0.05, "size": 1.25, "earn": 200.0},
	{"id": "gun_shotgun", "branch": "guns", "name": "Shotgun", "effect": "Wads of $10 notes, $400 a blast, 1.5 a second.", "live": true,
		"bill": 10.0, "rate": 1.5, "bills": 40, "pellets": 5, "spread": 0.14, "size": 1.6, "earn": 2000.0},
	{"id": "gun_rifle", "branch": "guns", "name": "Assault rifle", "effect": "$20 notes, $6K a second.", "live": false,
		"bill": 20.0, "rate": 10.0, "bills": 30, "pellets": 1, "spread": 0.02, "size": 1.8, "earn": 20000.0},
	{"id": "gun_lmg", "branch": "guns", "name": "Machine gun", "effect": "Straps of $50 notes, $60K a second.", "live": false,
		"bill": 50.0, "rate": 12.0, "bills": 100, "pellets": 1, "spread": 0.06, "size": 2.0, "earn": 200000.0},
	{"id": "gun_sniper", "branch": "guns", "name": "Sniper rifle", "effect": "Cases of $100 notes, $600K a second.", "live": false,
		"bill": 100.0, "rate": 0.6, "bills": 10000, "pellets": 1, "spread": 0.0, "size": 2.4, "earn": 2000000.0},
	{"id": "gun_rocket", "branch": "guns", "name": "Rocket launcher", "effect": "Pallets of $500 notes, $6M a second.", "live": false,
		"bill": 500.0, "rate": 0.8, "bills": 15000, "pellets": 1, "spread": 0.02, "size": 2.8, "earn": 20000000.0},
	{"id": "gun_drones", "branch": "guns", "name": "Drone swarm", "effect": "Twenty drones of $1,000 notes, $60M a second.", "live": false,
		"bill": 1000.0, "rate": 20.0, "bills": 3000, "pellets": 1, "spread": 0.0, "size": 1.0, "earn": 200000000.0},
	{"id": "paper", "branch": "ammo", "name": "Paper bills", "effect": "Flutter where they will.", "value": "paper", "live": true},
	{"id": "rolled", "branch": "ammo", "name": "Rolled bills", "effect": "Fly straighter and further.", "value": "rolled", "live": false},
	{"id": "feather", "branch": "ammo", "name": "Feather bills", "effect": "Float, and drift onto crowds.", "value": "feather", "live": false},
	{"id": "gift", "branch": "finance", "name": "Gift", "effect": "Money for nothing: the trigger.", "value": "gift", "live": true},
	{"id": "invest", "branch": "finance", "name": "Invest", "effect": "A contract, on right click: all you can buy of a business, in a shot.", "value": "invest", "live": true},
	{"id": "credit", "branch": "finance", "name": "Line of credit", "effect": "Lend, and be owed.", "value": "credit", "live": false},
]
const START := ["gun_pistol", "paper", "gift", "invest"]

var owned: Array = START.duplicate()  # node ids (saved)
var held := "gun_pistol"              # the gun in hand (saved)
var _w: World


func _init(world: World = null) -> void:
	_w = world


static func node(id: String) -> Dictionary:
	for n in NODES:
		if n.id == id:
			return n
	return {}


static func in_branch(branch: String) -> Array:
	return NODES.filter(func(n): return n.branch == branch)


func owns(id: String) -> bool:
	return id in owned or id in START  # (a save from before the guns lists no pistol)


## Whether `id` is the next step up its branch (the one before it owned, it not yet).
func can_unlock(id: String) -> bool:
	var n := node(id)
	if n.is_empty() or owns(id):
		return false
	var ladder := in_branch(n.branch)
	var i := ladder.find(n)
	return i == 0 or owns(ladder[i - 1].id)


## The hero is given `id`. Returns whether it was unlocked.
func unlock(id: String) -> bool:
	if not can_unlock(id):
		return false
	owned.append(id)
	return true


# ---------------------------------------------------------------- the guns

## The next gun up (not owned), or {} when there is none that works yet.
func next_gun() -> Dictionary:
	for n in in_branch("guns"):
		if not owns(n.id):
			return n if n.live else {}
	return {}


## The gun that has been earned and waits to be fitted at a bench, or "".
func to_fit() -> String:
	var n := next_gun()
	return n.id if not n.is_empty() and _w != null and _w.ledger.given >= float(n.earn) else ""


## A bank's bench fits the gun that has been earned, and puts it in hand. Returns its id, or "" if none waits.
func fit() -> String:
	var id := to_fit()
	if id != "" and unlock(id):
		held = id
		return id
	return ""


## The guns owned, in order.
func guns() -> Array:
	return in_branch("guns").filter(func(n): return owns(n.id) and n.live)


## The gun in hand.
func gun() -> Dictionary:
	return node(held) if owns(held) else node(START[0])


## The next (+1) or last (-1) of the owned guns into hand. Returns whether it changed.
func cycle(step: int) -> bool:
	var all := guns()
	var i := all.find(gun())
	var to: String = all[posmod(i + step, all.size())].id
	if to == gun().id:
		return false
	held = to
	return true


func bill_value() -> float:
	return float(gun().bill)


func shots_per_second() -> float:
	return float(gun().rate)


## The money one shot of the gun in hand prints.
func shot_value() -> float:
	return float(gun().bill) * int(gun().bills)


## And a second of it.
func money_a_second() -> float:
	return shot_value() * shots_per_second()


func ammo() -> String:
	for n in in_branch("ammo"):
		if owns(n.id) and n.live:
			return n.value  # (only paper works yet)
	return "paper"


## Whether the gun can write contracts.
func invests() -> bool:
	return owns("invest")
