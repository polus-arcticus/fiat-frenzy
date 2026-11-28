## VIEW PART. A small farm tractor under whoever drives it (the drone's view faces -Z), fitted for the work in hand: a seed
## drill or a spreader's hopper behind, or a harvester's header across the front (Crops stage "tool").
class_name TractorView
extends Node3D

const SEAT := 0.15         # how far the driver is raised: low enough in the cab that the body hides their legs
const PAINT := Color(0.74, 0.2, 0.14)
const TYRE := Color(0.12, 0.12, 0.14)
const METAL := Color(0.62, 0.64, 0.68)
const HOPPER := Color(0.85, 0.68, 0.2)

var tool := ""


func _init(fitted := "") -> void:
	name = "Tractor"
	tool = fitted
	Look.box(self, Vector3(0.9, 0.4, 1.7), Vector3(0, 0.62, 0), PAINT)                      # the body
	Look.box(self, Vector3(0.62, 0.34, 0.7), Vector3(0, 0.9, -0.6), PAINT)                  # the bonnet
	Look.box(self, Vector3(0.08, 0.5, 0.08), Vector3(0.22, 1.25, -0.8), TYRE)               # the exhaust
	Look.box(self, Vector3(0.5, 0.45, 0.08), Vector3(0, 1.05, 0.62), TYRE)                  # the seat back
	for x in [-0.62, 0.62]:
		Look.box(self, Vector3(0.26, 0.92, 0.92), Vector3(x, 0.46, 0.5), TYRE)              # the big back wheels...
		Look.box(self, Vector3(0.18, 0.5, 0.5), Vector3(x * 0.92, 0.25, -0.75), TYRE)       # ...and the front ones
	match fitted:
		"drill":
			Look.box(self, Vector3(2.0, 0.3, 0.35), Vector3(0, 0.55, 1.35), HOPPER)
			for k in 8:
				Look.box(self, Vector3(0.05, 0.4, 0.05), Vector3(-0.87 + k * 0.25, 0.2, 1.4), METAL)
		"spreader":
			Look.box(self, Vector3(1.0, 0.55, 0.6), Vector3(0, 0.95, 1.35), HOPPER)
			Look.box(self, Vector3(0.5, 0.06, 0.5), Vector3(0, 0.55, 1.45), METAL)
		"head":
			Look.box(self, Vector3(2.4, 0.22, 0.5), Vector3(0, 0.35, -1.5), HOPPER)
			Look.box(self, Vector3(2.4, 0.08, 0.08), Vector3(0, 0.62, -1.68), METAL)
			for k in 7:
				Look.box(self, Vector3(0.05, 0.34, 0.05), Vector3(-1.1 + k * 0.37, 0.48, -1.68), METAL)
