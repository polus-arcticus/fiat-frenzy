## VIEW PART. The water stand's still (StandWorks): the barrel of unfiltered water (Lockers) feeds a pot on a flame, one
## draught a craft (the dial goes round once for it); the steam goes over a copper pipe and drips into the clean jug, and cups
## stand ready beside it. The jug shows how many as a level.
class_name WaterWorks
extends StandWorks

const CLEAN := Color(0.42, 0.74, 0.95)
const COPPER := Color(0.78, 0.45, 0.22)
const STEEL := Color(0.45, 0.47, 0.52)
const TANK := 0.58       # how tall the water stands in a full tank, and a full jug
const DRIP_SECONDS := 0.7
const BLOB := Vector3(0.07, 0.1, 0.07)  # a flame, a drop

var _clean: MeshInstance3D
var _flames: Array[MeshInstance3D] = []
var _lid: Node3D
var _steam: GPUParticles3D
var _drip: MeshInstance3D
var _needle: Node3D        # the dial: once round a craft


func _build() -> void:
	# the dial, where the street sees it
	Look.cylinder(self, 0.18, 0.05, Vector3(0.75, TOP + 0.22, -0.2), Color(0.94, 0.93, 0.88), Vector3(PI / 2.0, 0, 0))
	Look.box(self, Vector3(0.14, 0.05, 0.1), Vector3(0.75, TOP + 0.025, -0.2), STEEL)
	_needle = Node3D.new()
	_needle.position = Vector3(0.75, TOP + 0.22, -0.235)
	add_child(_needle)
	Look.box(_needle, Vector3(0.025, 0.15, 0.01), Vector3(0, 0.065, 0), Color(0.62, 0.28, 0.24))
	# the burner, its flames, the pot and its lid
	Look.cylinder(self, 0.2, 0.06, Vector3(0.16, TOP + 0.03, 0.0), Color(0.16, 0.16, 0.18))
	for k in 7:
		var a := TAU * k / 7.0
		_flames.append(_glow(BLOB, Vector3(0.16 + cos(a) * 0.15, TOP + 0.11, sin(a) * 0.15), Color(1.0, 0.62 if k % 2 == 0 else 0.4, 0.12)))
	Look.cylinder(self, 0.19, 0.3, Vector3(0.16, TOP + 0.32, 0.0), STEEL)
	_lid = Node3D.new()
	_lid.position = Vector3(0.16, TOP + 0.49, 0.0)
	add_child(_lid)
	Look.cylinder(_lid, 0.21, 0.04, Vector3.ZERO, STEEL.lightened(0.2))
	Look.blob(_lid, Vector3(0.1, 0.08, 0.1), Vector3(0, 0.05, 0), Color(0.15, 0.15, 0.16))
	# the pipe: up from the pot, over, and down into the jug, with a coil on the way down to cool it
	Look.box(self, Vector3(0.045, 0.3, 0.045), Vector3(0.05, TOP + 0.66, 0.0), COPPER)
	Look.box(self, Vector3(0.52, 0.045, 0.045), Vector3(-0.2, TOP + 0.8, 0.0), COPPER)
	Look.box(self, Vector3(0.045, 0.14, 0.045), Vector3(-0.45, TOP + 0.73, 0.0), COPPER)
	for k in 3:
		Look.cylinder(self, 0.07, 0.02, Vector3(-0.2 - k * 0.07, TOP + 0.8, 0.0), COPPER.lightened(0.15), Vector3(0, 0, PI / 2.0))
	# the clean jug, its tap, the drop falling into it
	_clean = Look.cylinder(self, 0.19, 1.0, Vector3.ZERO, CLEAN)
	_glass(0.22, TANK, Vector3(-0.45, TOP + TANK * 0.5, 0.0))
	Look.box(self, Vector3(0.08, 0.06, 0.14), Vector3(-0.45, TOP + 0.08, -0.26), STEEL)
	_drip = _glow(BLOB * 0.7, Vector3(-0.45, TOP + 0.66, 0.0), CLEAN)
	# cups, in a pyramid at the end
	for row in 3:
		for n in 3 - row:
			goods.append(Look.cylinder(self, 0.065, 0.11, Vector3(-0.83 + (n - (2 - row) * 0.5) * 0.14, TOP + 0.055 + row * 0.115, -0.24), Color(0.96, 0.97, 0.98)))
	_steam = _puffs(Vector3(0.16, TOP + 0.56, 0.0), Color(1, 1, 1, 0.55))


func _stock(out_part: float) -> void:
	super(out_part)
	_level(_clean, Vector3(-0.45, TOP, 0.0), out_part)


func _work(on: bool) -> void:
	var done := machine.craft_progress if on else 0.0
	_needle.rotation.z = done * TAU  # (clockwise from the street)
	for k in _flames.size():
		_flames[k].visible = on
		_flames[k].scale = BLOB * Vector3(0.8, 1.0 + 0.6 * absf(sin(_time * 11.0 + k * 1.9)), 0.8)
	_lid.position.y = TOP + 0.49 + (0.025 * maxf(0.0, sin(_time * 17.0) * sin(_time * 5.0)) if on else 0.0)  # (it rattles)
	_steam.emitting = on
	_drip.visible = on
	var fall := fposmod(_time, DRIP_SECONDS) / DRIP_SECONDS
	_drip.position.y = lerpf(TOP + 0.66, TOP + 0.06 + TANK * full(), fall * fall)


# A column of water standing on `foot`, `part` of a full vessel.
func _level(water: MeshInstance3D, foot: Vector3, part: float) -> void:
	var tall := TANK * clampf(part, 0.0, 1.0)
	water.visible = tall > 0.0
	water.scale = Vector3(1.0, maxf(0.02, tall), 1.0)
	water.position = foot + Vector3(0, maxf(0.02, tall) * 0.5, 0)


func _glass(radius: float, height: float, at: Vector3) -> void:
	var g := Look.cylinder(self, radius, height, at, Color.WHITE)
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(0.82, 0.92, 1.0, 0.22)
	paint.roughness = 0.1
	g.material_override = paint
