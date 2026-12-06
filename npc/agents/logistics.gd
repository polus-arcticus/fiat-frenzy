## Planet Crafter's logistics with people as the drones. Machines offer items from their output
## inventories and want items in their input inventories; an idle drone looks for a supply that answers
## its most pressing demand (Needs.demands), walks there, and moves the item, paying with a plain number
## moving between wallets. What each kind of errand involves (buying, warmth, repairs, a cart runner's deliveries, collecting
## bottles, field work, loose money) is its own class (Errand); here they are planned, walked to and carried out alike.
class_name Logistics
extends RefCounted

const TRADE_REACH := 2.0
const DISTANCE_COST := 0.02  # a shopper weighs a price against this much per unit of walking
const ARRIVE := 0.3          # close enough to its own stand-off point
const SLOT_RADIUS := 1.5     # how far from a stand they stand (inside TRADE_REACH, and clear of its counter)

var _w: World
var supply: Supply
var hauling: Hauling
var collecting: Collecting
var fieldwork: Fieldwork
var queues := Queueing.new()
var vocations: Array[Errand] = []  # asked after the bars, in this order (Needs.demands): a new vocation takes its place here
var _errands := {}                 # id -> Errand: every kind there is
var _other: Errand                 # (buying whatever else: nothing asks for it by name)


func _init(world: World) -> void:
	_w = world
	supply = Supply.new(world)
	hauling = Hauling.new(world)
	collecting = Collecting.new(world)
	fieldwork = Fieldwork.new(world)
	# (a runner's part before their next load: whether anyone sells it is for the planner to find out. Loose money last:
	# it is only worth a detour when there is nothing better to do; and a book only when there is nothing else at all)
	vocations = [RepairErrand.new(world), RigErrand.new(world), hauling, collecting, fieldwork, CashErrand.new(world),
		ReadErrand.new(world), SwapErrand.new(world), BookBuyErrand.new(world)]
	var survival: Array = [WarmthErrand.new(world)]
	for cls in Drone.eaten_classes():
		survival.append(BuyErrand.new(world, cls))
	for e: Errand in survival + vocations:
		_errands[e.id()] = e
	_other = BuyErrand.new(world)


## The kind of errand a job is for (`job["for"]`).
func errand(id: String) -> Errand:
	return _errands.get(id, _other)


func act(d: Drone, dt: float) -> void:
	if d.sheltered_in != null or d.unconscious() or d.aloof:
		return
	if d.job.is_empty():
		d.job = plan(d)
	if d.job.is_empty():
		var post = _idle_post(d)
		if post != null and d.pos.distance_to(post) > 0.5:
			_w.walking.step(d, post, dt)
		else:
			d.route = PackedVector2Array()
		return
	if not _still_valid(d, d.job):
		d.job = {}
		return
	var kind := errand(d.job["for"])
	if kind.lines_up(d.job):
		var m: Machine = d.job.target
		if queues.place(d, m) != 0 and _gives_up_place(d):  # (the one at the front is being served: they stay)
			queues.leave(d, m)
			d.job = {}  # next tick they plan again, and what they need most is first
			return
		if not queues.wait(d, m, dt, _w.walking, _w.needs.pace(d, d.job)):
			return
		queues.leave(d, m)
		var served := d.job
		complete(d, served)
		if is_same(d.job, served):
			d.job = {}
		return
	var stand: Vector2 = d.job.stand
	if d.pos.distance_to(stand) > ARRIVE:
		_w.walking.step(d, stand, dt * _w.needs.pace(d, d.job))
		return
	d.route = PackedVector2Array()
	var done := d.job
	if kind.work(d, done, dt) and is_same(d.job, done):  # a pickup sets up its own drop; anything else is simply finished
		d.job = {}


## Is someone waiting in a line (or on the way to one) now so much in need of something else that they should leave it? They
## do when another survival bar has fallen below Queueing.LEAVE_BELOW and is clearly lower than the one they are queuing for
## (a drink, while they wait for food), and there is somewhere that can answer it. Back in need of the first, they join its
## line at the back, like anyone arriving.
func _gives_up_place(d: Drone) -> bool:
	var own: String = Needs.NEED_OF.get(d.job["for"], "")
	var own_bar: float = d.bars[own] if own != "" else 1.0
	for cls in Needs.NEED_OF:
		var bar: String = Needs.NEED_OF[cls]
		if cls == d.job["for"] or d.bars[bar] >= Queueing.LEAVE_BELOW or d.bars[bar] > own_bar - Queueing.LEAVE_MARGIN:
			continue
		var answer = supply.warmth_job(d) if cls == "warmth" else supply.best_supply(d, cls)
		if not answer.is_empty() if answer is Dictionary else answer != null:
			return true
	return false


## Where a drone waits when it has nothing to do: a vendor behind their stand, a runner at home. Null for everyone else (they
## stay where they are).
func _idle_post(d: Drone):
	var m = _w.machine_of(d)
	if m != null:
		return m.post()
	if d.kind in ["runner", "medic"] and d.home.is_finite():
		return d.home
	return null


func plan(d: Drone) -> Dictionary:
	for cls in _w.needs.demands(d):
		var job := errand(cls).job(d)
		if not job.is_empty():
			job["stand"] = stand_point(d, job)
			return job
	return {}


## Where this drone will stand to do its job: its own place near the target, so nobody ends up on
## anyone else's coordinates. The place is picked by how many other drones are already heading for the
## same target (so it is deterministic, and costs one pass over the drones). Where that is, is the errand's (Errand.stand).
func stand_point(d: Drone, job: Dictionary) -> Vector2:
	var target = job.target
	var rank := 0
	for o in _w.zones.drones_in(d.zone):
		if o != d and not o.job.is_empty() and is_same(o.job.target, target):  # (a target may be a tile's name: see Borders)
			rank += 1
	return errand(job["for"]).stand(d, job, rank)


func _still_valid(d: Drone, job: Dictionary) -> bool:
	return errand(job["for"]).still_valid(d, job)


## At the target: do what the errand does there. (A dormant tile's summary calls this too, with no walk first: see
## TileSummary.)
func complete(d: Drone, job: Dictionary) -> void:
	errand(job["for"]).complete(d, job)


## A machine's takings go to its owner, less the heroes' shares (each into their own pocket, whether or not they are here).
func pay_supplier(s: Machine, price: float) -> void:
	s.sold_total += 1
	s.revenue_total += price
	s.refresh()
	_w.drone(s.owner).wallet += _w.ledger.share_out(s.equity, price)
