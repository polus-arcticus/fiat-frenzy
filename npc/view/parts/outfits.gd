## VIEW PART. How the town's people are dressed: one table of outfits over the same rigged models (so every animation is the
## same). A model's colours are painted on its vertices, so an outfit swaps them, drops what it doesn't wear (the builder's
## hard hat, reflective bands and hammer) and pins what it does to the bones: hats, aprons, a backpack, a camera. Skin and
## hair (and for passersby, the colours) go by the person's uid, so the same person looks the same every time. Each dressed
## mesh is made once and shared.
class_name Outfits
extends RefCounted

const BUILDER := preload("res://assets/models/builder.glb")
const SUIT := preload("res://assets/models/banker.glb")
## What each part of a model is painted (as imported).
const PAINT := {
	"builder": {"vest": ["ff2c02"], "shirt": ["0b2872"], "legs": ["071131"], "boots": ["1c0b03"], "skin": ["944623"], "hair": ["0b0503"],
		"hat": ["e28c02"], "bands": ["cfe21a"], "tools": ["272b31", "401a06"]},
	"suit": {"jacket": ["080a0f"], "tie": ["720305"], "skin": ["cd8452"], "hair": ["050302"]},
}
const SKINS := ["#f1cba8", "#e0ac81", "#c68b63", "#9b6a47", "#6f4a33"]
const HAIRS := ["#1d1410", "#4a2f1b", "#8a5a2b", "#c9a255", "#6d6a68", "#8c3b22"]
## outfit -> {model, colours {part: colour}, off [parts it doesn't wear], wear [[piece, colour]], legs_bare}; `variants`: more
## sets of the same, one of them each person's.
const BARE := ["hat", "bands", "tools"]
const TABLE := {
	"builder": {"model": "builder"},
	"bakery": {"model": "builder", "off": BARE, "colours": {"vest": "#f6f3ea", "shirt": "#f6f3ea", "legs": "#77736d"},
		"wear": [["toque", "#fbfaf5"], ["apron", "#d9a05b"]]},
	"lemonade": {"model": "builder", "off": BARE, "colours": {"vest": "#f7d531", "shirt": "#fff4c4", "legs": "#4c7c3c"},
		"wear": [["visor", "#2f9d55"], ["apron", "#fdfdf6"]]},
	"thrift": {"model": "builder", "off": BARE, "colours": {"vest": "#7f4f96", "shirt": "#cfa3dc", "legs": "#493a52"},
		"wear": [["scarf", "#d1475c"]]},
	"camp": {"model": "builder", "off": ["hat", "bands"], "colours": {"vest": "#8d5735", "shirt": "#c19463", "legs": "#3d2e22"},
		"wear": [["beanie", "#35475f"]]},
	"electronics": {"model": "builder", "off": BARE, "colours": {"vest": "#2c6f8f", "shirt": "#cfe6ee", "legs": "#2b3440"},
		"wear": [["visor", "#2c6f8f"], ["apron", "#3b4350"]]},
	"wasteman": {"model": "builder", "off": BARE, "colours": {"vest": "#5b7a3a", "shirt": "#c9c08a", "legs": "#4a3f2a"},
		"wear": [["bucket", "#8aa04c"], ["apron", "#7a5a2e"]]},
	"wizard": {"model": "builder", "off": BARE, "colours": {"vest": "#3b2766", "shirt": "#5a3f8f", "legs": "#2a1c48"},
		"wear": [["robe", "#3b2766"], ["beard", "#d9d6cc"], ["pointed", "#3b2766"]]},
	"tent": {"model": "builder", "off": BARE, "colours": {"vest": "#3a63ab", "shirt": "#87a8de", "legs": "#27334c"},
		"wear": [["beanie", "#c43c3c"], ["bobble", "#f2ede0"]]},
	"farmer": {"model": "builder", "off": BARE, "colours": {"vest": "#3d608c", "shirt": "#b53c2f", "legs": "#3d608c"},
		"wear": [["straw", "#dcb75c"]]},
	"runner": {"model": "builder", "off": ["hat", "tools"], "colours": {"vest": "#ece52c", "shirt": "#474c55", "legs": "#2b2f37", "bands": "#e6e9ec"},
		"wear": [["cap", "#f2761f"], ["satchel", "#8a5a30"]]},
	"attendant": {"model": "builder", "off": BARE, "colours": {"vest": "#2f8048", "shirt": "#e2ead9", "legs": "#2e3c30"},
		"wear": [["cap", "#2f8048"], ["apron", "#1f5a32"]]},
	"medic": {"model": "builder", "off": ["tools"], "colours": {"vest": "#61ad81", "bands": "#eef1f4", "hat": "#f9f9f7", "shirt": "#f7f7fa", "legs": "#4a7661"},
		"wear": [["cross", "#e0262b"]]},
	"walker": {"model": "builder", "off": BARE, "variants": [
		{"colours": {"vest": "#5d7d4a", "shirt": "#d8d2bd", "legs": "#37475f"}, "wear": []},
		{"colours": {"vest": "#9c3d4a", "shirt": "#9c3d4a", "legs": "#2c2f38"}, "wear": [["beanie", "#2c2f38"]]},
		{"colours": {"vest": "#8e949c", "shirt": "#3f6f9a", "legs": "#5b5148"}, "wear": [["tote", "#d9c79a"]]},
		{"colours": {"vest": "#d98c3f", "shirt": "#f0e6d2", "legs": "#33506e"}, "wear": [["satchel", "#5a4030"]]}]},
	"tourist": {"model": "builder", "off": BARE, "legs_bare": true, "variants": [
		{"colours": {"vest": "#25bdb8", "shirt": "#25bdb8"}, "wear": [["shorts", "#c9b486"], ["bucket", "#f1e6c8"], ["backpack", "#e0574a"], ["camera", "#26242c"]]},
		{"colours": {"vest": "#f4736c", "shirt": "#fbe3c0"}, "wear": [["shorts", "#4d6a8c"], ["visor", "#fbfaf5"], ["backpack", "#2f8f8a"], ["camera", "#26242c"]]},
		{"colours": {"vest": "#f0b52e", "shirt": "#f0b52e"}, "wear": [["shorts", "#6f7f4a"], ["straw", "#e6cf8a"], ["camera", "#26242c"]]},
		{"colours": {"vest": "#9d7fd6", "shirt": "#e9defa"}, "wear": [["shorts", "#e9e0cc"], ["cap", "#f06a9a"], ["backpack", "#f0b52e"]]}]},
	"commuter": {"model": "suit", "variants": [
		{"colours": {"jacket": "#2f3542", "tie": "#b02a30"}, "wear": []},
		{"colours": {"jacket": "#24385c", "tie": "#d9a826"}, "wear": [["satchel", "#3a2a1e"]]},
		{"colours": {"jacket": "#5a5148", "tie": "#2f7d62"}, "wear": []},
		{"colours": {"jacket": "#74787f", "tie": "#5b3f8c"}, "wear": [["tote", "#2f3542"]]}]},
}
static var _meshes := {}  # key -> ArrayMesh


## The outfit `d` wears, or "" for someone dressed as their model comes (the story's own).
static func of(d: Drone, w: World) -> String:
	if d.look in ["walker", "tourist", "commuter"] and d.kind == "passerby":
		return d.look
	if d.kind == "medic" and d.look == "":
		return "medic"
	if d.kind == "runner" and d.look == "":
		return "runner"
	if d.kind == "attendant":
		return "attendant"
	if d.kind == "vendor" and d.look == "":
		var m := w.machine_of(d)
		return RoleLooks.outfit(Workers.trade_of(m.kind)) if m != null else "builder"  # (dressed by their stand's trade)
	return ""


## A number all the person's own looks come from.
static func seed_of(uid: String) -> int:
	return uid.md5_text().substr(8, 6).hex_to_int() if uid != "" else 2


## What tells one dressed look from another: the outfit, the colours picked, skin and hair.
static func key(outfit: String, uid := "") -> String:
	var n := seed_of(uid)
	var variants: int = TABLE[outfit].get("variants", []).size()
	return "%s|%d|%d|%d" % [outfit, n % variants if variants > 0 else 0, (n / 7) % SKINS.size(), (n / 53) % HAIRS.size()]


## Someone of `uid` dressed in `outfit`, ready to put in a view (like Look.model).
static func model(outfit: String, uid := "") -> Node3D:
	var picks := key(outfit, uid).split("|")
	var row: Dictionary = TABLE[outfit]
	var dress: Dictionary = row.variants[int(picks[1])] if row.has("variants") else row
	var n: Node3D = Look.model(SUIT if row.model == "suit" else BUILDER)
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var cache := key(outfit, uid)
	if not _meshes.has(cache):
		_meshes[cache] = _painted(mi.mesh, row, dress, SKINS[int(picks[2])], HAIRS[int(picks[3])])
	var paint := mi.mesh.surface_get_material(0)
	mi.mesh = _meshes[cache]
	mi.mesh.surface_set_material(0, paint)
	var skeleton: Skeleton3D = n.find_child("Skeleton3D", true, false)
	for piece in dress.get("wear", []):
		_pin(skeleton, piece[0], Color(piece[1]))
	return n


# The mesh in the outfit's colours: vertex by vertex, and without the triangles of what isn't worn.
static func _painted(src: Mesh, row: Dictionary, dress: Dictionary, skin: String, hair: String) -> ArrayMesh:
	var swap := {}  # painted colour -> what it is now
	var gone := {}  # painted colour -> true: not worn
	var parts: Dictionary = PAINT[row.model]
	var colours: Dictionary = dress.get("colours", {})
	for part in parts:
		var to: Variant = null
		if part == "skin":
			to = skin
		elif part == "hair":
			to = hair
		elif part == "legs" and row.get("legs_bare", false):
			to = skin
		elif colours.has(part):
			to = colours[part]
		for painted in parts[part]:
			if part in row.get("off", []):
				gone[painted] = true
			elif to != null:
				swap[painted] = Color(str(to)).srgb_to_linear()  # (vertex colours are linear)
	var arrays := src.surface_get_arrays(0)
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var was := PackedStringArray()
	for i in cols.size():
		var k := cols[i].to_html(false)
		was.append(k)
		if swap.has(k):
			cols[i] = swap[k]
	arrays[Mesh.ARRAY_COLOR] = cols
	if not gone.is_empty():
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for t in range(0, index.size(), 3):
			if not gone.has(was[index[t]]):
				kept.append_array(index.slice(t, t + 3))
		arrays[Mesh.ARRAY_INDEX] = kept
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


# Pins a piece to the bone that carries it. Places are the model's own (it faces +z, its crown at 1.76 m).
static func _pin(skeleton: Skeleton3D, piece: String, colour: Color) -> void:
	match piece:
		"toque":
			_round(skeleton, "head", 0.112, 0.112, 0.07, Vector3(0, 1.775, 0), colour)
			_round(skeleton, "head", 0.15, 0.12, 0.15, Vector3(0, 1.88, 0), colour)
		"cap":
			_box(skeleton, "head", Vector3(0.235, 0.075, 0.245), Vector3(0, 1.775, -0.005), colour)
			_box(skeleton, "head", Vector3(0.18, 0.018, 0.11), Vector3(0, 1.745, 0.165), colour)
		"visor":
			_box(skeleton, "head", Vector3(0.232, 0.035, 0.245), Vector3(0, 1.73, 0), colour)
			_box(skeleton, "head", Vector3(0.19, 0.018, 0.12), Vector3(0, 1.72, 0.17), colour)
		"beanie":
			_box(skeleton, "head", Vector3(0.238, 0.11, 0.255), Vector3(0, 1.775, -0.003), colour)
		"bobble":
			_round(skeleton, "head", 0.05, 0.035, 0.07, Vector3(0, 1.855, 0), colour)
		"scarf":
			_box(skeleton, "head", Vector3(0.24, 0.08, 0.255), Vector3(0, 1.765, -0.01), colour)
			_box(skeleton, "head", Vector3(0.235, 0.2, 0.04), Vector3(0, 1.64, -0.125), colour)
		"straw":
			_round(skeleton, "head", 0.25, 0.25, 0.018, Vector3(0, 1.755, 0), colour)
			_round(skeleton, "head", 0.115, 0.095, 0.095, Vector3(0, 1.81, 0), colour)
			_round(skeleton, "head", 0.118, 0.115, 0.025, Vector3(0, 1.778, 0), Color(0.55, 0.25, 0.2))
		"bucket":
			_round(skeleton, "head", 0.19, 0.15, 0.035, Vector3(0, 1.745, 0), colour)
			_round(skeleton, "head", 0.135, 0.11, 0.1, Vector3(0, 1.805, 0), colour)
		"robe":  # a skirt down to the shins, tied with rope
			_round(skeleton, "hips", 0.3, 0.19, 0.66, Vector3(0, 0.66, 0), colour)
			_round(skeleton, "hips", 0.2, 0.2, 0.045, Vector3(0, 0.99, 0), Color(0.62, 0.5, 0.3))
		"beard":  # long and unkempt, down the chest
			_box(skeleton, "head", Vector3(0.17, 0.13, 0.06), Vector3(0, 1.52, 0.13), colour)
			_box(skeleton, "head", Vector3(0.1, 0.16, 0.045), Vector3(0.01, 1.39, 0.15), colour, Vector3(0, 0, 0.08))
		"pointed":  # a wide brim and a tall point, bent over, with a star
			_round(skeleton, "head", 0.23, 0.23, 0.018, Vector3(0, 1.75, 0), colour)
			_round(skeleton, "head", 0.13, 0.05, 0.28, Vector3(0, 1.9, 0), colour)
			_round(skeleton, "head", 0.05, 0.005, 0.17, Vector3(0.04, 2.09, -0.01), colour, Vector3(0, 0, -0.55))
			_box(skeleton, "head", Vector3(0.05, 0.05, 0.01), Vector3(0, 1.85, 0.112), Color(0.96, 0.82, 0.3), Vector3(0, 0, PI / 4.0))
		"apron":
			_box(skeleton, "chest", Vector3(0.22, 0.22, 0.02), Vector3(0, 1.2, 0.13), colour)
			_box(skeleton, "hips", Vector3(0.32, 0.46, 0.02), Vector3(0, 0.83, 0.128), colour)
		"backpack":
			_box(skeleton, "chest", Vector3(0.3, 0.36, 0.14), Vector3(0, 1.25, -0.185), colour)
			for x in [-0.12, 0.12]:
				_box(skeleton, "chest", Vector3(0.04, 0.34, 0.015), Vector3(x, 1.29, 0.12), colour.darkened(0.25))
		"satchel":
			_box(skeleton, "hips", Vector3(0.09, 0.2, 0.24), Vector3(0.245, 0.93, -0.02), colour)
			_box(skeleton, "chest", Vector3(0.045, 0.52, 0.015), Vector3(0.02, 1.24, 0.12), colour, Vector3(0, 0, -0.68))
		"tote":
			_box(skeleton, "hips", Vector3(0.07, 0.26, 0.26), Vector3(-0.25, 0.86, 0.0), colour)
		"camera":
			_box(skeleton, "chest", Vector3(0.14, 0.095, 0.06), Vector3(0, 1.17, 0.15), colour)
			_round(skeleton, "chest", 0.03, 0.03, 0.04, Vector3(0, 1.17, 0.19), Color(0.35, 0.55, 0.75), Vector3(PI / 2.0, 0, 0))
			for x in [-0.07, 0.07]:
				_box(skeleton, "chest", Vector3(0.018, 0.26, 0.012), Vector3(x, 1.32, 0.122), colour, Vector3(0, 0, x * 3.2))
		"shorts":
			for side in [["thigh.L", -0.102], ["thigh.R", 0.102]]:
				var x: float = side[1] if (skeleton.get_bone_global_rest(skeleton.find_bone(side[0])).origin.x < 0.0) == (side[1] < 0.0) else -side[1]
				_box(skeleton, side[0], Vector3(0.148, 0.36, 0.18), Vector3(x, 0.77, 0.0), colour)
			_box(skeleton, "hips", Vector3(0.352, 0.12, 0.212), Vector3(0, 0.95, 0), colour)
		"cross":  # a red cross on a white patch, on the chest of the vest
			_box(skeleton, "chest", Vector3(0.14, 0.14, 0.008), Vector3(0, 1.3, 0.128), Color(0.98, 0.98, 0.98))
			_box(skeleton, "chest", Vector3(0.105, 0.034, 0.008), Vector3(0, 1.3, 0.134), colour)
			_box(skeleton, "chest", Vector3(0.034, 0.105, 0.008), Vector3(0, 1.3, 0.134), colour)


# A holder on `bone` in which places are the model's own, at rest.
static func _on(skeleton: Skeleton3D, bone: String) -> Node3D:
	var held := skeleton.get_node_or_null("Wear_" + bone.replace(".", "_"))
	if held != null:
		return held.get_child(0)
	var attach := BoneAttachment3D.new()
	attach.name = "Wear_" + bone.replace(".", "_")
	attach.bone_name = bone
	skeleton.add_child(attach)
	var rest := Node3D.new()
	rest.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse()
	attach.add_child(rest)
	return rest


static func _box(skeleton: Skeleton3D, bone: String, size: Vector3, at: Vector3, colour: Color, turned := Vector3.ZERO) -> void:
	Look.box(_on(skeleton, bone), size, at, colour, turned).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# A round piece: `bottom` and `top` its radii.
static func _round(skeleton: Skeleton3D, bone: String, bottom: float, top: float, height: float, at: Vector3, colour: Color, turned := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = height
	shape.radial_segments = 10
	shape.rings = 0
	mi.mesh = shape
	mi.material_override = Look.tinted(colour)
	mi.position = at
	mi.rotation = turned
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_on(skeleton, bone).add_child(mi)
