## A street as somewhere to put things: a SITE, {point on the centre line, along, out toward the buildings, width of the
## carriageway, line: how far out the building line is; far: how far the one across the street is, only where that side has
## room too}, and the places along it. What stands where on a site is whoever lays
## it out's to say (the atom: Atom.LAYOUT); SiteFinder looks for a street that has room for it.
class_name StreetFrame
extends RefCounted


## An open street through `at`, running east (the default site, where there is no map).
static func open_site(at: Vector2) -> Dictionary:
	return {"point": at, "along": Vector2(1, 0), "out": Vector2(0, 1), "width": 7.0, "line": 6.0}


## A ring's site in a square, not along a street: {"plaza": true}, its middle `middle`, the way in toward `entrance` (a
## direction, `out`).
static func ring_site(middle: Vector2, entrance: Vector2) -> Dictionary:
	var out := entrance.normalized()
	return {"plaza": true, "point": middle, "out": out, "along": out.orthogonal(), "width": 7.0, "line": 6.0}


## The point `along` metres down the site's street, placed across it: "kerb" (just on the pavement), "wall" (this far in from
## the building line), or "road" (this far out from the kerb into the carriageway). `far`: the same on the other side of the
## street (a site that has one).
static func spot(site: Dictionary, along: float, across: String, by: float, far := false) -> Vector2:
	var kerb: float = float(site.width) * 0.5
	var lateral: float = kerb + by
	if across == "wall":
		lateral = maxf(float(site.far if far else site.line) - by, kerb + 0.5)
	elif across == "road":
		lateral = kerb - by
	return (site.point as Vector2) + (site.along as Vector2) * along + (site.out as Vector2) * (-lateral if far else lateral)


## `spot` for a layout's row: [metres along, across, by], and true for the far side.
static func place(site: Dictionary, row: Array) -> Vector2:
	return spot(site, row[0], row[1], row[2], is_far(row))


static func is_far(row: Array) -> bool:
	return row.size() > 3 and row[3]


## Which way something at a layout's row faces: toward the middle of the street.
static func facing(site: Dictionary, row: Array) -> Vector2:
	return site.out if is_far(row) else -(site.out as Vector2)
