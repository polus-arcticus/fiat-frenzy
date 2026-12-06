## CONTROLLER. Every frame, tells the HUD and the beacon what the model says: the hero's bars and cash, the clock,
## the gun, whoever is aimed at, the objective (Quests: a quest if one is on, otherwise a guide's), the news feed, and
## "picked up $N". The HUD itself only draws what it is given.
class_name HudPresenter
extends RefCounted

var world: World
var hud: Hud
var player: PlayerController
var gun: GunController
var inventory: InventoryScreen
var marker: MarkerView

var _events_seen := 0
var _picked_up := 0.0
var _pickup_in := 0.0


func _init(w: World, h: Hud, p: PlayerController, g: GunController, inv: InventoryScreen, m: MarkerView) -> void:
	world = w
	hud = h
	player = p
	gun = g
	inventory = inv
	marker = m


## Money the hero picked up since last time, to be reported in a batch.
func picked_up(amount: float) -> void:
	_picked_up += amount


func update(delta: float, time_scale: float) -> void:
	_pickup_in -= delta
	if _pickup_in <= 0.0:
		_pickup_in = 0.5
		if _picked_up > 0.0:
			hud.notify("picked up $%d" % roundi(_picked_up))
			_picked_up = 0.0
	hud.show_player(world.player, world.ledger.player_cash)
	hud.show_world(world, time_scale)
	hud.show_gun(world.gun_tree.gun().name, world.gun_tree.money_a_second())
	hud.show_phone(world.phone.charge if world.phone.owned() else -1.0, world.phone.charging())
	var aimed: Drone = null if inventory.visible or world.phone.screen_on else gun.aim().drone
	hud.show_offer(world.gun.offer(aimed) if aimed != null and world.gun_tree.invests() and gun.enabled and not gun.suppressed else {})
	hud.show_target(aimed, world)
	world.quests.watch(player.ground_pos())
	for line in world.quests.take_news():
		hud.notify(line)  # what the player has just done, in words
	var now := world.quests.objective()
	hud.show_objective(now.get("text", ""))
	var m: Variant = now.get("at")
	if m == null:
		marker.hide_marker()
	else:
		marker.point_at(m, "%d m" % int(player.ground_pos().distance_to(m)), player.ground_pos())
	while _events_seen < world.events.size():
		hud.notify(world.events[_events_seen])
		_events_seen += 1


## Where the beacon points, or null.
func current_marker() -> Variant:
	return world.quests.objective().get("at")
