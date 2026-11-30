## VIEW (HUD part). The crosshair, and over it what a contract would buy of whoever it is on.
class_name Crosshair
extends RefCounted

var label: Label

var _dot: Control


func build(root: Control) -> void:
	_dot = Control.new()
	_dot.set_anchors_preset(Control.PRESET_CENTER)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.draw.connect(func():
		_dot.draw_circle(Vector2.ZERO, 3.5, Color(1, 0.98, 0.9, 0.95))
		_dot.draw_arc(Vector2.ZERO, 8.0, 0, TAU, 24, Ui.INK, 1.6))
	root.add_child(_dot)
	label = Ui.label(_dot, "", 22)  # over the dot (its Control sits at the screen's centre): the target card is under it
	label.position = Vector2(-150, -62)
	label.size = Vector2(300, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(1, 0.98, 0.9))  # (light, outlined: it stands over the street and its names)
	label.add_theme_color_override("font_outline_color", Ui.INK)
	label.add_theme_constant_override("outline_size", 10)


## The line over the crosshair ("" for none).
func show_offer(text: String) -> void:
	label.text = text
