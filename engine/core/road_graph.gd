## The streets as a graph, so drones walk along them instead of through buildings. Polylines are added
## from the district data; points within half a metre of each other are the same junction.
class_name RoadGraph
extends RefCounted

const SNAP := 0.5
const SHORTCUT := 12.0  # closer than this and a drone just walks straight there

## Closer than this and a drone walks straight there (the navigation grid takes it round anything in the way). A tile sets it to
## its market's length: the stalls there are nearer each other than to any street.
var shortcut := SHORTCUT
var _astar := AStar2D.new()
var _ids := {}  # snapped key -> point id
var _points := PackedVector2Array()
var _piece := PackedInt32Array()  # which connected piece of streets each point is of, as a forest (_of_piece)
const CELL := 32.0   # metres a side of the squares the points are sorted into
var _cells := {}     # Vector2i -> the ids of the points in it: the nearest is found by looking outward, not at every point
var _lo := Vector2i.ZERO  # the squares that have any, from...
var _hi := Vector2i.ZERO  # ...to


## `every` > 0 also puts a point every that many metres along each stretch. The map only has points where a street bends, and a
## walker joins the graph at its nearest point: on a long straight street (a square mapped as one line) that can be far off, or
## on another street, and a trip of twenty metres went round the block. (A tile's streets are added this way; the story's
## Frankfurt, laid out round its own, is not.)
func add_polyline(pts: PackedVector2Array, every := 0.0) -> void:
	var prev := -1
	for i in pts.size():
		var stops: Array[Vector2] = [pts[i]]
		if every > 0.0 and i > 0:
			var a := pts[i - 1]
			var n := floori(a.distance_to(pts[i]) / every)
			stops = []
			for k in range(1, n + 1):
				stops.append(a.lerp(pts[i], float(k) / float(n + 1)))
			stops.append(pts[i])
		for p in stops:
			var id := _id_for(p)
			if prev >= 0 and prev != id and not _astar.are_points_connected(prev, id):
				_astar.connect_points(prev, id)
				_piece[_of_piece(prev)] = _of_piece(id)
			prev = id


func _id_for(p: Vector2) -> int:
	var key := Vector2i(roundi(p.x / SNAP), roundi(p.y / SNAP))
	if _ids.has(key):
		return _ids[key]
	var id := _points.size()
	_points.append(p)
	_piece.append(id)
	var cell := Vector2i((p / CELL).floor())
	_lo = cell if id == 0 else _lo.min(cell)
	_hi = cell if id == 0 else _hi.max(cell)
	if not _cells.has(cell):
		_cells[cell] = []
	_cells[cell].append(id)
	_astar.add_point(id, p)
	_ids[key] = id
	return id


## Where the street point `id` (see `nearest`) is.
func point(id: int) -> Vector2:
	return _points[id]


func point_count() -> int:
	return _points.size()


# The one point that stands for the connected piece of streets `id` is in.
func _of_piece(id: int) -> int:
	while _piece[id] != id:
		_piece[id] = _piece[_piece[id]]
		id = _piece[id]
	return id


## The street point nearest `p`; of the connected piece `piece` only, if given.
func nearest(p: Vector2, piece := -1) -> int:
	if _points.is_empty():
		return -1
	var best := -1
	var best_d := INF
	var at := Vector2i((p / CELL).floor())
	# Ring by ring outward from p's square, until no square further out could hold anything nearer. (Of points as near as each
	# other, the first added: as a look at every one would find.)
	var out := maxi(0, maxi(maxi(_lo.x - at.x, at.x - _hi.x), maxi(_lo.y - at.y, at.y - _hi.y)))
	var furthest := maxi(maxi(absi(at.x - _lo.x), absi(at.x - _hi.x)), maxi(absi(at.y - _lo.y), absi(at.y - _hi.y)))
	while out <= furthest:
		if best >= 0 and (out - 1) * CELL > sqrt(best_d):
			break
		for x in range(at.x - out, at.x + out + 1):
			var edge := x == at.x - out or x == at.x + out
			for y in range(at.y - out, at.y + out + 1, 1 if edge or out == 0 else 2 * out):
				for i: int in _cells.get(Vector2i(x, y), []):
					var d := _points[i].distance_squared_to(p)
					if (d < best_d or (d == best_d and i < best)) and (piece < 0 or _of_piece(i) == piece):
						best_d = d
						best = i
		out += 1
	return best


## The waypoints from `from` to `to`, ending exactly at `to`.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	if _points.is_empty() or from.distance_to(to) < shortcut:
		out.append(to)
		return out
	var a := nearest(from)
	var b := nearest(to)
	if _of_piece(a) != _of_piece(b):  # (an end beside a stretch joined to nothing: join the streets at the other end's
		var far_end := nearest(to, _of_piece(a))  # piece where that leaves the shorter way off them. With no way between
		var near_end := nearest(from, _of_piece(b))  # them at all, they walked straight at it, through whatever stood there.)
		if _points[far_end].distance_to(to) - _points[b].distance_to(to) <= _points[near_end].distance_to(from) - _points[a].distance_to(from):
			b = far_end
		else:
			a = near_end
	if a != b:
		out = _astar.get_point_path(a, b)
	out.append(to)
	return out
