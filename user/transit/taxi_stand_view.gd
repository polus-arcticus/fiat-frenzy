## VIEW. A taxi stand's sign: a post at the kerb with a yellow TAXI board and the stand's name over it.
class_name TaxiStandView
extends Node3D

const POLE := Color(0.24, 0.26, 0.30)


## The sign for `stand` (Taxis.stands).
func setup(stand: Dictionary) -> TaxiStandView:
	name = "TaxiStand"
	position = Ground.at(stand.sign)
	var toward: Vector2 = (stand.at as Vector2) - (stand.sign as Vector2)
	rotation.y = atan2(toward.x, toward.y)
	Look.box(self, Vector3(0.09, 2.5, 0.09), Vector3(0, 1.25, 0), POLE)
	Look.box(self, Vector3(0.85, 0.45, 0.08), Vector3(0, 2.6, 0), TaxiView.SIGN_COLOR)
	for face in [-1.0, 1.0]:
		var l := Look.label3d(self, "TAXI", Vector3(0, 2.6, face * 0.06), 64, 80.0)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.fixed_size = false
		l.pixel_size = 0.005
		l.no_depth_test = false
		l.modulate = TaxiView.TRIM
		l.rotation.y = 0.0 if face > 0.0 else PI
	Look.label3d(self, str(stand.name).capitalize(), Vector3(0, 3.15, 0), 24, 30.0)
	return self
