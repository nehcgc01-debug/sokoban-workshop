extends "res://tests/test_tree.gd"

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://seasons.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	for i in 12:
		scene.start(i)
		var route = scene.PUZZLES[i][1]
		var outfit = scene.suit
		for j in 4:
			scene.change()
			assert(scene.suit == (outfit+j+1)%4)
		scene.toggle()
		var charge = scene.energy
		for dir in scene.DIR:
			if scene.plan(scene.DIR[dir]).is_empty():
				scene.step(dir)
				assert(scene.energy == charge and scene.history.is_empty())
				break
		scene.restart()
		for k in route:
			scene.help()
			assert(scene.message.contains("能力") or scene.message.contains("普通"))
			var power = k == k.to_lower()
			if power:
				scene.toggle()
			var before = [scene.player,scene.boxes.duplicate(),scene.energy,scene.suit]
			scene.step(k.to_upper())
			assert(scene.energy == before[2]-int(power))
			scene.change()
			scene.undo()
			assert(before == [scene.player,scene.boxes,scene.energy,scene.suit])
			if power:
				scene.toggle()
			scene.step(k.to_upper())
		assert(scene.won and scene.history.size() == route.length())
		assert(scene.energy == 0)
		await process_frame
	var check_save = ConfigFile.new()
	assert(check_save.load(scene.SAVE) == OK)
	for i in 12:
		assert(check_save.get_value("steps",str(i)) == scene.PUZZLES[i][1].length())
	scene.queue_free()
	await create_timer(0.8).timeout
	print("SEASONS TESTS PASSED")
	finish_tests()
