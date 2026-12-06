## VIEW PART. The four little bars over a drone's head: money (green) above hunger, thirst and warmth, so who is broke
## shows from across the street: an empty money bar, and no dark notches. The dark strip above it has a notch for every
## order of magnitude of money (see Wealth: $10, $100, $1,000, $10,000) and the bar fills toward the next. A bar of several
## levels (hunger: Drone.BARS) has a deep red strip of its own, a third of it for each level full. It faces the
## camera, and drops down beside someone who is lying down. Reads a Drone; owns nothing.
class_name BarsRig
extends Node3D

const BAR_W := 0.62
const BAR_H := 0.07
const COLORS := {"money": Color(0.32, 0.74, 0.36), "share": Color(0.93, 0.76, 0.24),"hunger": Color(0.9, 0.58, 0.22), "thirst": Color(0.28, 0.62, 0.92), "warmth": Color(0.93, 0.32, 0.24)}
const STANDING_Y := 2.56
const LYING_Y := 1.2

const TIER := Color(0.16, 0.52, 0.28)  # the dark strip above the money bar: one notch per order of magnitude
const STACK := Color(0.62, 0.07, 0.09)  # the strip above a bar of several levels
const BORDER := Color(0.97, 0.95, 0.88, 0.96)  # a pale frame round every bar, so the dark green (and the rest) stands out from its backing
const STRIP_ROOM := 0.1  # the height a strip takes between its bar and the row above

var _fills := {}  # bar name -> the quad whose width shows the level
var _tier: MeshInstance3D  # money's strip
var _stacks := {}  # bar name -> its strip, for a bar of several levels
var _strip_parts: Array[MeshInstance3D] = []
var _share_parts: Array = []  # the ownership bar, shown only over someone who runs a business


func _init() -> void:
	name = "Bars"
	position = Vector3(0, STANDING_Y, 0)
	var y := 0.0
	for key in ["money", "share"] + Drone.NEEDS:
		var stacked: bool = not key in ["money", "share"] and int(Drone.BARS[key].levels) > 1
		if stacked:
			y -= STRIP_ROOM
			_stacks[key] = _strip(y, STACK)
		var frame := _quad(Vector3(0, y, 0), 0.0, BORDER, -1, BAR_W + 0.08, BAR_H + 0.07)
		var back := _quad(Vector3(0, y, 0), 0.0, Color(0.1, 0.09, 0.14, 1.0), 0, BAR_W + 0.04, BAR_H + 0.03)
		_fills[key] = _quad(Vector3(-BAR_W * 0.5, y, 0.002), BAR_W * 0.5, COLORS.get(key, Color(0.7, 0.7, 0.7)), 1, BAR_W, BAR_H)
		if key == "share":
			_share_parts = [frame, back, _fills[key]]
		y -= BAR_H + 0.03
	_tier = _strip(0.0, TIER)


## A thin strip over the bar at `y`, with its frame and backing. Returns the quad whose width shows how full it is.
func _strip(y: float, color: Color) -> MeshInstance3D:
	var sy := y + BAR_H * 0.5 + 0.045
	_strip_parts.append(_quad(Vector3(0, sy, 0), 0.0, BORDER, -1, BAR_W + 0.08, 0.09))
	_strip_parts.append(_quad(Vector3(0, sy, 0), 0.0, Color(0.1, 0.09, 0.14, 1.0), 0, BAR_W + 0.04, 0.05))
	var fill := _quad(Vector3(-BAR_W * 0.5, sy, 0.002), BAR_W * 0.5, color, 1, BAR_W, 0.035)
	_strip_parts.append(fill)
	return fill


## A flat quad. `anchor` shifts the mesh so scaling x grows it from the left edge.
func _quad(at: Vector3, anchor: float, color: Color, priority: int, w: float, h: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	q.center_offset = Vector3(anchor, 0, 0)
	mi.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = priority
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 18.0
	add_child(mi)
	return mi


## Fills the bars from the drone, turns to face `camera`, and hides when `shown` is false.
## `money`: their money bar ({tier, progress}: Levels.money_bar). `share`: how much of their business the hero owns, or -1 if
## they run none (that bar is not shown).
func refresh(drone: Drone, shown: bool, camera: Camera3D, money := {"tier": 0, "progress": 0.0}, share := -1.0) -> void:
	if camera != null:
		global_basis = camera.global_basis
	for key in _fills:
		var level: float = float(money.progress) if key == "money" else (maxf(0.0, share) if key == "share" else Drone.level_progress(drone.bars[key]))
		_fills[key].scale.x = maxf(0.001, level)
		_fills[key].get_parent().visible = shown
	for part in _share_parts:
		part.visible = shown and share >= 0.0
	_tier.scale.x = maxf(0.001, float(money.tier) / float(Wealth.MAX_TIER))
	for key in _stacks:
		_stacks[key].scale.x = maxf(0.001, float(Drone.full_levels(drone.bars[key])) / float(Drone.BARS[key].levels))
	for part in _strip_parts:
		part.visible = shown


## Moves toward the lying-down height (k is how far to ease this frame).
func lower(lying: bool, k: float) -> void:
	position.y = lerpf(position.y, LYING_Y if lying else STANDING_Y, k)
