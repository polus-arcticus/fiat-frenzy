## VIEW. The popup market a two-sided town makes of its street (Atom.market): poles along both sides of the aisle, strings of
## bulbs and bunting slung across it in turn, a cloth banner over each end, crates by the stalls that face each other and
## crates to sit on round the fire. The bulbs glow, and at night a few of them light the aisle (group "night_lights": DayNight).
## Nothing here is solid and the model knows none of it: it only dresses where the stalls stand.
## A town in a ring (Atom.ring_middle) gets the same round it: poles between the stalls, the strings from pole to pole all the
## way round, and the banner over the way in.
class_name MarketView
extends Node3D

const SPAN := 5.5        # metres between one pair of poles and the next
const HIGH := 3.5        # how high the strings are tied
const SAG := 0.45
const BEHIND := 0.35     # how far behind the stalls' line a pole stands
const CLEAR := 1.4       # and how far along from a stall at the kerb
const BULBS := [Color(1.0, 0.85, 0.5), Color(1.0, 0.6, 0.35), Color(1.0, 0.95, 0.75), Color(0.7, 0.9, 1.0)]
const FLAGS := [Color(0.9, 0.35, 0.3), Color(0.98, 0.8, 0.3), Color(0.3, 0.6, 0.75), Color(0.4, 0.65, 0.35), Color(0.95, 0.95, 0.9)]
const WOOD := Color(0.45, 0.33, 0.24)
const CRATE := Color(0.62, 0.46, 0.28)

static var _glows: Dictionary[Color, StandardMaterial3D] = {}


## Dresses the market of `city` (nothing if it has none), as a child of `parent`, laid out in the world's own metres.
static func dress(parent: Node3D, city: Machine, w: World) -> MarketView:
	var market := Atom.market(city)
	var middle := Atom.ring_middle(city)
	if market.is_empty() and not middle.is_finite():
		return null
	var view := MarketView.new()
	view.name = "Market"
	view.top_level = true
	parent.add_child(view)
	if middle.is_finite():
		view._build_ring(city, w, middle)
	else:
		view._build(city, w, market)
	return view


func _build_ring(city: Machine, w: World, middle: Vector2) -> void:
	var drink: Vector2 = city.residence.slots.water_stand.at
	var entrance := (drink - middle).angle() - TAU / Atom.RING_STEPS  # (food and drink stand either side of the way in)
	var tops: Array = []  # a pole's top between each two places, round from the way in; null where a wall is in the way
	for k in Atom.RING_STEPS:
		var at := middle + Vector2.from_angle(entrance + TAU * (k + 0.5) / Atom.RING_STEPS) * (Atom.RING - 2.2)  # (clear of the tents' doors)
		if w.nav.blocked(city.zone, at):
			tops.append(null)
			continue
		var foot := Ground.at(at)
		Look.box(self, Vector3(0.09, HIGH, 0.09), foot + Vector3(0, HIGH * 0.5, 0), WOOD)
		tops.append(foot + Vector3(0, HIGH, 0))
	for k in tops.size():
		var a = tops[k]
		var b = tops[(k + 1) % tops.size()]
		if a != null and b != null:
			_string(a, b, k % 2 == 0)
			if k % 3 == 1:
				_light((a as Vector3).lerp(b, 0.5) - Vector3(0, SAG + 0.2, 0))
	_banner([tops.back(), tops.front()], -Vector2.from_angle(entrance), "MARKET GREEN" if w.in_park(middle) else "MARKET SQUARE")
	_seats(city, w, func(at: Vector2): return at.distance_to(middle) < 3.0)


func _build(city: Machine, w: World, market: Dictionary) -> void:
	var from: Vector2 = market.from
	var to: Vector2 = market.to
	var side: Vector2 = market.side
	var half: float = market.half
	var along := (to - from).normalized()
	var length := from.distance_to(to)
	var spans := maxi(1, ceili(length / SPAN))
	var kerbside: Array = city.residence.slots.values().filter(func(s): return absf(absf(((s.at as Vector2) - from).dot(side)) - half) < 0.3)
	var tops: Array = []  # [near, far] pole tops, from one end to the other; null where a wall is in the way
	for k in spans + 1:
		var u := length * k / spans
		while kerbside.any(func(s): return absf(((s.at as Vector2) - from).dot(along) - u) < CLEAR) and u < length + 2.0 * CLEAR:
			u += 0.5  # (not through a stall's counter)
		var pair: Array = []
		for s in [-1.0, 1.0]:
			var at: Vector2 = from + along * u + side * s * (half + BEHIND)
			if w.nav.blocked(city.zone, at):
				pair.append(null)
				continue
			var foot := Ground.at(at)
			Look.box(self, Vector3(0.09, HIGH, 0.09), foot + Vector3(0, HIGH * 0.5, 0), WOOD)
			pair.append(foot + Vector3(0, HIGH, 0))
		tops.append(pair)
	for k in tops.size():
		var near = tops[k][0]
		var far = tops[k][1]
		if near != null and far != null:
			_string(near, far, k % 2 == 0)
			if k % 4 == 2:
				_light((near as Vector3).lerp(far, 0.5) - Vector3(0, SAG + 0.2, 0))
		if k + 1 < tops.size():  # (and from pole to pole along each side, bunting)
			for s in 2:
				if tops[k][s] != null and tops[k + 1][s] != null:
					_string(tops[k][s], tops[k + 1][s], false)
	_banner(tops.front(), along, "STREET MARKET")
	_banner(tops.back(), -along, "STREET MARKET")
	var dice := RandomNumberGenerator.new()
	dice.seed = city.uid.hash()
	for s in kerbside:  # crates stacked at the end of a stall's counter
		var beside: Vector2 = (s.at as Vector2) + along * 1.55 + (s.front as Vector2) * -0.2
		if not w.nav.blocked(city.zone, beside):
			var foot := Ground.at(beside)
			Look.box(self, Vector3(0.5, 0.34, 0.45), foot + Vector3(0, 0.17, 0), CRATE, Vector3(0, dice.randf_range(-0.3, 0.3), 0))
			Look.box(self, Vector3(0.38, 0.28, 0.36), foot + Vector3(0.05, 0.48, 0), CRATE.darkened(0.15), Vector3(0, dice.randf_range(-0.5, 0.5), 0))
	_seats(city, w, func(at: Vector2): return Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at) <= 8.0)


## Round the market's own fire (those `its` says are), somewhere to sit.
func _seats(city: Machine, w: World, its: Callable) -> void:
	for fire in w.fires:
		if fire.zone != city.zone or not its.call(fire.pos):
			continue
		for turn in [0.4, 2.0, 3.6, 5.2]:
			var seat: Vector2 = fire.pos + Vector2.from_angle(turn) * 1.5
			if not w.nav.blocked(city.zone, seat):
				Look.box(self, Vector3(0.6, 0.3, 0.4), Ground.at(seat) + Vector3(0, 0.15, 0), CRATE.darkened(0.1), Vector3(0, -turn + PI / 2.0, 0))


## A string from `a` to `b`, sagging, hung with bulbs (`lit`) or little flags.
func _string(a: Vector3, b: Vector3, lit: bool) -> void:
	var pieces := maxi(3, int(a.distance_to(b) / 0.55))
	var last := a
	for i in range(1, pieces + 1):
		var t := float(i) / pieces
		var next := a.lerp(b, t) - Vector3(0, SAG * 4.0 * t * (1.0 - t), 0)
		var cord := Look.box(self, Vector3(0.015, 0.015, last.distance_to(next)), (last + next) * 0.5, Look.INK)
		cord.basis = Basis.looking_at(next - last)
		if i < pieces:
			if lit:
				_bulb(next - Vector3(0, 0.08, 0), BULBS[i % BULBS.size()])
			else:
				var flag := Look.box(self, Vector3(0.16, 0.16, 0.01), next - Vector3(0, 0.1, 0), FLAGS[i % FLAGS.size()])
				flag.basis = Basis.looking_at(Vector3(b.z - a.z, 0, a.x - b.x)) * Basis(Vector3.BACK, PI / 4.0)  # (a diamond, facing across the string)
		last = next


func _bulb(at: Vector3, color: Color) -> void:
	if not _glows.has(color):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = color
		_glows[color] = paint
	var bulb := Look.blob(self, Vector3(0.11, 0.14, 0.11), at, color)
	bulb.material_override = _glows[color]


func _light(at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.omni_range = 8.0
	lamp.light_energy = 0.9
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.visible = false
	lamp.add_to_group("night_lights")
	add_child(lamp)


## A cloth between the two poles of an end, lettered on both faces; `inward` is the way into the market.
func _banner(pair: Array, inward: Vector2, text: String) -> void:
	if pair[0] == null or pair[1] == null:
		return
	var a: Vector3 = pair[0]
	var b: Vector3 = pair[1]
	var middle := a.lerp(b, 0.5) + Vector3(0, 0.15, 0)
	var turn := atan2(-inward.x, -inward.y)  # (its face to whoever comes in)
	Look.box(self, Vector3(a.distance_to(b), 0.04, 0.04), middle + Vector3(0, 0.3, 0), WOOD, Vector3(0, turn, 0))
	Look.box(self, Vector3(2.8, 0.6, 0.03), middle, Color(0.85, 0.35, 0.3), Vector3(0, turn, 0))
	for face in [0.0, PI]:
		var words := Look.label3d(self, text, Vector3.ZERO, 48, 60.0)
		words.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		words.no_depth_test = false
		words.fixed_size = false
		words.pixel_size = 0.0058
		words.double_sided = false
		words.rotation.y = turn + face
		words.position = middle + Basis(Vector3.UP, turn + face) * Vector3(0, 0, 0.03)
