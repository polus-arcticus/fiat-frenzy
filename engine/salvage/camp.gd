## A homeless camp among the bike scrap: the salvage trade. Its keeper puts together old skateboards from the scrap the runners
## bring; at level 2, a bike camp, the player may switch it over to old bikes and back (Catalog, Levels.switch_to). Both sell at
## their flat price, cheap and slow (ItemDef.speed); a runner buys one of the bikes for their own level 2 (Runner.LADDER). Its
## scrap gathers in a garbage bin beside it (WasteBin).
class_name Camp
extends RefCounted

const KEEPER_WALLET := 10.0  # (enough to pay the runners' fee on a first load of scrap)
const PILE_AT := Vector2(4.5, 0.0)  # where its pile lies, from the camp: along the street, clear of what stands beside the stall
const FIRE_AT := Vector2(-3.5, 0.0)  # and its own barrel fire, the other side (a camp in a park: its keeper lives by it)


## A camp founded in play (the hero put a camp kit down in a park: Placing): pitched with its own fire, a newcomer keeping it.
## What is new is told to the views (World.arrivals). Returns the camp.
static func found(w: World, at: Vector2, toward_street: Vector2, zone: String) -> Machine:
	var was := w.build_zone
	w.build_zone = zone
	var camp := pitch(w, at, toward_street, KEEPER_WALLET, "scrap_camp", "Scrap mechanic", true)
	w.build_zone = was
	var keeper := w.drone(camp.owner)
	keeper.arrived_at = w.clock.time
	w.arrivals.append(camp)
	w.arrivals.append(keeper)
	w.arrivals.append(w.fires[w.fires.size() - 1])
	w.zones.invalidate()
	w.events.append("t=%d a camp was pitched in the park: %s keeps it" % [w.clock.time, keeper.label])
	return camp


## Pitches a camp at `at`, its counter facing `toward_street`, with a pile of scrap beside it. Its keeper gets a tent in the
## zone's tent city if there is one with room; or, `with_fire`, the camp has a barrel fire of its own and its keeper lives by it
## (a camp in a park: Placing). Returns the camp. Any stall that works the street's scrap is pitched the same
## way (`kind`: the thrift stall too, which stitches coats from it).
static func pitch(w: World, at: Vector2, toward_street: Vector2, wallet := KEEPER_WALLET, kind := "scrap_camp", label := "Scrap mechanic", with_fire := false, home: Machine = null, pile := Vector2.INF) -> Machine:
	var keeper := w.add_stall(kind, at, toward_street, wallet)  # (open, with a few things already made)
	keeper.profession = label  # (what they are called: their name is their own)
	var camp := w.machine_of(keeper)
	var along := Vector2(-toward_street.y, toward_street.x)
	if with_fire:  # (a park camp shares the town's scrap: a pile of its own doubled what the runner hauls, and the fees he earns)
		w.add_fire(at + along * FIRE_AT.x + toward_street * FIRE_AT.y)
		return camp
	var beside: Vector2 = pile if pile.is_finite() else at + along * PILE_AT.x + toward_street * PILE_AT.y  # (a ring says where)
	w.add_bin("garbage", beside).front = toward_street
	if home != null:  # (a newcomer to that tent city: the tent that was waiting for them)
		keeper.bed = home.uid
		return camp
	for m in w.zones.machines_in(keeper.zone):
		if m.residence != null and m.working and w.lodging.room_for(m) > 0:
			keeper.bed = m.uid
			w.lodging.set_tents(m, maxi(m.residence.tents, w.lodging.housed(m).size()))
			w.lodging.pitch_tent(m, keeper, at + Atom.beside_of(toward_street), toward_street)
			break
	return camp
