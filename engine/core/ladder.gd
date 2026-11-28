## The levels of one kind of business (a stand, a hauler), bottom up, and the one price curve they all climb: each level costs
## ten times the one before. Levels count from 1; the first row is how a business starts out. Adding a level to a trade is adding
## a row (see Catalog, Runner.LADDER); how one is reached is Levels' business.
class_name Ladder
extends RefCounted

const FIRST_PRICE := 50.0  # dollars for level 2
const FACTOR := 10.0       # each level after costs this many times the one before

var rows: Array[LevelDef] = []


## `levels`: the rows from level 2 up, each the fields of a LevelDef; `base` the fields of level 1.
func _init(base := {}, levels: Array = []) -> void:
	rows.append(LevelDef.new(base))
	for fields in levels:
		rows.append(LevelDef.new(fields))


## What reaching `level` costs.
static func price(level: int) -> float:
	return 0.0 if level <= 1 else FIRST_PRICE * pow(FACTOR, level - 2)


## The highest level there is a row for.
func top() -> int:
	return rows.size()


## The row of the level above `level`, or null at the top.
func next(level: int) -> LevelDef:
	return rows[level] if level < rows.size() else null


## What `field` is at `level`: the highest row up to it that says.
func at(level: int, field: String) -> Variant:
	for k in range(mini(level, rows.size()) - 1, -1, -1):
		var v: Variant = rows[k].get(field)
		if not v.is_empty():
			return v
	return rows[0].get(field)


## The same, for one of the rows' stats; `otherwise` if no row up to `level` names it.
func stat(level: int, key: String, otherwise: Variant = 0.0) -> Variant:
	for k in range(mini(level, rows.size()) - 1, -1, -1):
		if rows[k].stats.has(key):
			return rows[k].stats[key]
	return otherwise


## Everything opened up to `level`, in the order of the rows.
func opened(level: int) -> Array:
	var out: Array = []
	for k in mini(level, rows.size()):
		out.append_array(rows[k].opens)
	return out


## The level that opens `product`, or 0 if no row does.
func opening(product: String) -> int:
	for k in rows.size():
		if product in rows[k].opens:
			return k + 1
	return 0
