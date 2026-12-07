## VIEW. The 2D overlay. It is a layer that holds a few parts and the odd line of text, and a single place the
## controllers talk to: the player panel (clock, money, gun mode, your bars), the card for whoever you aim at, the
## crosshair and what a contract would buy, and the loose lines (objective, controls hint, prompt, caption, news feed). It only
## displays what it is told.
class_name Hud
extends CanvasLayer

var player_panel := PlayerPanel.new()
var card := TargetCard.new()
var crosshair := Crosshair.new()

var _objective: Label
var _hint: Label
var _prompt: Label
var _caption: Label
var _caption_tween: Tween
var _feed: Label
var _feed_lines: Array[String] = []


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	player_panel.build(root)
	card.build(root)
	crosshair.build(root)

	var top_right := Ui.panel(root, Control.PRESET_TOP_RIGHT, Vector2(-16, 16))
	top_right.custom_minimum_size.x = 360
	_objective = Ui.label(top_right, "", 17)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.custom_minimum_size.x = 340

	_feed = Ui.label(null, "", 15)
	_feed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # a long line wraps rather than running under the hint bar
	_feed.custom_minimum_size.x = 400
	var feed_box := Ui.panel(root, Control.PRESET_BOTTOM_LEFT, Vector2(16, -16))
	feed_box.get_child(0).add_child(_feed)
	feed_box.modulate.a = 0.85

	_hint = Ui.label(null, "", 14)
	var hint_box := Ui.panel(root, Control.PRESET_BOTTOM_RIGHT, Vector2(-16, -16))
	hint_box.get_child(0).add_child(_hint)
	_hint.text = "WASD move · Shift run · Space jump · click use (up close) · hold LMB spray (further off) · RMB invest · V view · B board · C phone · L light · Tab inventory · M map · J quests · scroll guns · U gun · T time speed · F3 inspect · Esc back"

	_prompt = _outlined(root, "", 20, 8)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)  # (just under the crosshair, centred on it however long the line is)
	_prompt.offset_left = -450.0
	_prompt.offset_right = 450.0
	_prompt.offset_top = 36.0
	_prompt.offset_bottom = 70.0
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_caption = _outlined(root, "", 32, 10)
	_caption.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_caption.offset_top = 120
	_caption.offset_bottom = 240
	_caption.offset_left = 120   # inset from the edges (clear of the panels at the top corners), and wrapped
	_caption.offset_right = -120
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.modulate.a = 0.0


## Light text with an ink outline, for words that float over the world.
func _outlined(parent: Node, text: String, size: int, outline: int) -> Label:
	var l := Ui.label(parent, text, size)
	l.add_theme_color_override("font_color", Color(1, 0.98, 0.9))
	l.add_theme_color_override("font_outline_color", Ui.INK)
	l.add_theme_constant_override("outline_size", outline)
	return l


# What the controllers say to the HUD. The first group is passed on to the parts.

func show_world(w: World, time_scale: float) -> void:
	player_panel.show_world(w, time_scale)


func show_player(p: Drone, cash: float) -> void:
	player_panel.show_player(p, cash)


func show_gun(gun_name: String, a_second: float) -> void:
	player_panel.show_gun(gun_name, a_second)


func show_phone(charge: float, plugged: bool) -> void:
	player_panel.show_phone(charge, plugged)


func show_target(d: Drone, w: World) -> void:
	card.show_target(d, w)


## What a contract would do on whoever the crosshair is on (Gun.offer; {} for nothing to say).
func show_offer(offer: Dictionary) -> void:
	var text := ""
	if not offer.is_empty():
		text = "right click: invest $%d: %d%%" % [offer.room, Equity.percent(offer.after)] if offer.room > 0.0 else "%d%%: all you can own for now" % Equity.percent(offer.share)
	crosshair.show_offer(text)


## A line of story across the top of the screen: fades in, holds, fades out.
func show_caption(text: String, seconds: float) -> void:
	_caption.text = text
	if _caption_tween:
		_caption_tween.kill()
	_caption_tween = create_tween()
	_caption_tween.tween_property(_caption, "modulate:a", 1.0, 0.3)
	_caption_tween.tween_interval(seconds)
	_caption_tween.tween_property(_caption, "modulate:a", 0.0, 0.6)


func show_prompt(text: String) -> void:
	_prompt.text = text


func show_objective(text: String) -> void:
	_objective.text = text


func notify(text: String) -> void:
	_feed_lines.append(text)
	while _feed_lines.size() > 5:
		_feed_lines.pop_front()
	_feed.text = "\n".join(_feed_lines)
