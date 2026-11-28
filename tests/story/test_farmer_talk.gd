## Story tests: what a farmer says about their crop (FarmerTalk).
extends TestCase


func test_a_farmer_tells_what_is_happening_to_the_crop_now() -> void:
	for item in Crops.TABLE:
		var w := World.new()
		var farmer := w.add_farm(item, Vector2.ZERO)
		w.begin_play()
		var m := w.machine_of(farmer)
		var talk := FarmerTalk.new()
		talk.world = w
		var stages: Array = Crops.of(item).stages
		for i in stages.size():
			m.crop.stage = i
			m.crop.work = 0.0
			var pages := talk.pages(m)
			check(pages.size() == 3 and pages[0] == stages[i].says and pages[1] == stages[i].fact, "%s, %s: their words and the fact" % [item, stages[i].id])
			var last: String = pages[2]
			check(last.contains(stages[i].job) if stages[i].has("work") else last.contains("Harvest in about"), "%s, %s: and where it stands (%s)" % [item, stages[i].id, last])
		m.working = false
		check(talk.pages(m)[2].contains("in pieces"), "%s: a wrecked stand grows nothing" % item)
		talk.free()
