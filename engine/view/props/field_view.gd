## VIEW. A farm's land as its crop has it (Crops): a teaching bed behind the stand, close up, with the plants as they stand at
## this stage, and (an open field on flat ground) the whole field tinted to match. While the farmer sows, the bed fills row by
## row; while they bring in the harvest, it empties to stubble. It only reads the model.
class_name FieldView
extends Node3D

const ACROSS := 9          # plants across the bed...
const ROWS := 7            # ...and rows back from the stand
const APART := 0.75
const BACK := 2.4          # metres behind the stand the bed starts
const GROUND_Y := 0.0085   # the tint over a field: above the map's own rows, under water, squares and streets
const SOIL := Color(0.42, 0.31, 0.22)
const STUBBLE := Color(0.78, 0.68, 0.42)
const GLASS_H := 2.6       # a cotton bed's glass roof
const GLASS := Color(0.7, 0.88, 0.95, 0.22)
const FRAME := Color(0.82, 0.85, 0.86)
## look: the plants' height and colour, what tops them (clear: nothing; `other`: every second plant's), and the field's tint.
const LOOKS := {
	"soil": {"h": 0.0, "leaf": SOIL, "top": Color.TRANSPARENT, "field": Color(0.50, 0.39, 0.28)},
	"shoots": {"h": 0.14, "leaf": Color(0.45, 0.72, 0.28), "top": Color.TRANSPARENT, "field": Color(0.52, 0.55, 0.30)},
	"winter": {"h": 0.12, "leaf": Color(0.36, 0.52, 0.32), "top": Color(0.93, 0.95, 0.97), "field": Color(0.66, 0.70, 0.66)},
	"stems": {"h": 0.45, "leaf": Color(0.33, 0.62, 0.24), "top": Color.TRANSPARENT, "field": Color(0.38, 0.62, 0.28)},
	"heads": {"h": 0.72, "leaf": Color(0.38, 0.60, 0.26), "top": Color(0.72, 0.80, 0.46), "field": Color(0.50, 0.66, 0.32)},
	"gold": {"h": 0.72, "leaf": Color(0.84, 0.70, 0.30), "top": Color(0.93, 0.78, 0.34), "field": Color(0.86, 0.72, 0.32)},
	"squares": {"h": 0.42, "leaf": Color(0.28, 0.52, 0.24), "top": Color(0.55, 0.74, 0.35), "field": Color(0.36, 0.54, 0.28)},
	"flowers": {"h": 0.6, "leaf": Color(0.28, 0.52, 0.24), "top": Color(0.97, 0.95, 0.88), "other": Color(0.92, 0.50, 0.66), "field": Color(0.40, 0.55, 0.32)},
	"bolls": {"h": 0.65, "leaf": Color(0.47, 0.36, 0.22), "top": Color(0.97, 0.97, 0.95), "field": Color(0.72, 0.66, 0.56)},
	"wands": {"h": 1.5, "leaf": Color(0.52, 0.45, 0.26), "top": Color(0.45, 0.62, 0.28), "field": Color(0.46, 0.55, 0.30)},
	"berries": {"h": 0.3, "leaf": Color(0.30, 0.56, 0.26), "top": Color(0.85, 0.16, 0.2), "other": Color(0.9, 0.3, 0.3), "field": Color(0.40, 0.58, 0.30)},
}

var machine: Machine

var _plants: Node3D
var _field: MeshInstance3D
var _shown := ""
var _clock := 0.0


func setup(m: Machine, w: World) -> FieldView:
	name = "Field"
	machine = m
	var glasshouse := m.item in ["cotton", "coffee_beans"]  # (cotton and coffee grow only under glass here, and strawberries where there is a glasshouse)
	for farm in w.farms:
		if (farm.post as Vector2).distance_to(m.pos) < 1.0:
			glasshouse = glasshouse or farm.kind == "glasshouse"
			if farm.has("poly") and not farm.get("built", false):
				_tint(farm.poly)
	_plants = Node3D.new()
	add_child(_plants)
	if glasshouse:
		_glass_over()
	refresh()
	return self


func _process(delta: float) -> void:
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.5
		refresh()


## A glass house over the bed (cotton grows only under glass here): posts, rails and a roof of clear panes, walked in under.
func _glass_over() -> void:
	var back: Vector2 = -machine.front
	var half_wide := ACROSS * APART * 0.5 + 0.35
	var deep := ROWS * APART + 0.7
	var mid: Vector2 = machine.pos + back * (BACK + ROWS * APART * 0.5)
	var house := Node3D.new()
	house.name = "Glass"
	house.position = Ground.at(mid)
	house.rotation.y = atan2(back.x, back.y)
	add_child(house)
	for x in [-half_wide, 0.0, half_wide]:
		for z in [-deep * 0.5, deep * 0.5]:
			Look.box(house, Vector3(0.07, GLASS_H, 0.07), Vector3(x, GLASS_H * 0.5, z), FRAME)
		Look.box(house, Vector3(0.07, 0.07, deep), Vector3(x, GLASS_H, 0), FRAME)
	for z in [-deep * 0.5, 0.0, deep * 0.5]:
		Look.box(house, Vector3(half_wide * 2.0, 0.07, 0.07), Vector3(0, GLASS_H, z), FRAME)
	var pane := Look.box(house, Vector3(half_wide * 2.0, 0.02, deep), Vector3(0, GLASS_H + 0.05, 0), Color.WHITE)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = GLASS
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pane.material_override = glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## How far through this stage's work, 0 to 1 (1 where there is none to do).
func _done() -> float:
	var need := machine.crop.work_needed(machine)
	return 1.0 if need <= 0.0 else machine.crop.work / need


## Redraws the bed (and the field's tint) when the crop has visibly moved on.
func refresh() -> void:
	var stage := machine.crop.now(machine)
	var done := int(_done() * ACROSS * ROWS)
	if machine.crop.held(machine) or machine.crop.standing > 0:
		done = 0  # (no room on the stand: it all stands here, fully grown)
	var key := "%s|%d" % [stage.id, done if stage.has("work") else 0]
	if key == _shown:
		return
	_shown = key
	for c in _plants.get_children():
		_plants.remove_child(c)
		c.queue_free()
	var look: Dictionary = LOOKS[stage.look]
	if _field != null:
		(_field.material_override as StandardMaterial3D).albedo_color = look.field
	var back: Vector2 = -machine.front
	var side := back.orthogonal()
	var wide := ACROSS * APART
	var deep := ROWS * APART
	var mid: Vector2 = machine.pos + back * (BACK + deep * 0.5)
	var soil := Look.box(_plants, Vector3(wide + 0.4, 0.05, deep + 0.4), Ground.at(mid, 0.03), SOIL)
	soil.rotation.y = atan2(back.x, back.y)
	for k in ACROSS * ROWS:
		var row := k / ACROSS
		var at: Vector2 = machine.pos + back * (BACK + (row + 0.5) * APART) + side * ((k % ACROSS - (ACROSS - 1) * 0.5) * APART)
		if stage.id == "sow":
			if k < done:  # (sown so far: a little mound each)
				Look.box(_plants, Vector3(0.18, 0.08, 0.18), Ground.at(at, 0.08), SOIL.darkened(0.3))
		elif stage.get("harvest", false) and k < done:
			Look.box(_plants, Vector3(0.22, 0.1, 0.22), Ground.at(at, 0.1), STUBBLE if machine.item == "grain" else look.leaf)
		else:
			_plant(at, look, k)


func _plant(at: Vector2, look: Dictionary, k: int) -> void:
	var h: float = look.h
	var thick := 0.08 if machine.item == "grain" else (0.12 if machine.item == "wood" else 0.32)  # (wheat in thin tufts, coppice in bare wands, cotton in bushes)
	Look.box(_plants, Vector3(thick, h, thick), Ground.at(at, 0.05 + h * 0.5), look.leaf)
	var top: Color = look.get("other", look.top) if k % 2 == 1 else look.top
	if top.a > 0.0:
		var size := Vector3(0.13, 0.2, 0.13) if machine.item == "grain" and h > 0.5 else Vector3(0.18, 0.12, 0.18)
		Look.box(_plants, size, Ground.at(at, 0.05 + h + size.y * 0.5), top)


# The whole field in one flat sheet of the stage's colour (a field on a hill keeps the map's rows: the sheet would cut it).
func _tint(poly: PackedVector2Array) -> void:
	if Ground.landform != null and not Ground.landform.flat:
		return
	var triangles := Geometry2D.triangulate_polygon(poly)
	if triangles.is_empty():
		return
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in triangles:
		points.append(Vector3(poly[i].x, GROUND_Y, poly[i].y))
		normals.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_field = MeshInstance3D.new()
	_field.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_field.material_override = mat
	_field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_field)
