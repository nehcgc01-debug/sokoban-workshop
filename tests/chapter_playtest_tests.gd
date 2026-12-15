extends SceneTree

const Log = preload("res://playtest_log.gd")
const Lamps = preload("res://tests/duet_tests.gd")
const Letters = preload("res://tests/spring_tests.gd")
const DUET = "res://duet/game.tscn"
const SPRING = "res://spring/book.tscn"

func _initialize():
	call_deferred("run")

func open_scene(path):
	change_scene_to_file(path)
	await scene_changed
	await process_frame
	return current_scene

func timeline(row, kinds, steps):
	var last = 0.0
	assert(row.events.size() == kinds.size())
	for i in kinds.size():
		var event = row.events[i]
		assert(event.type == kinds[i] and event.steps == steps[i])
		assert(event.time >= last and event.time <= row.seconds)
		last = event.time

func play_route(m, route, spring):
	for key in route:
		if key == "X":
			if spring:
				m.switch()
			else:
				m.change()
		elif spring:
			m.step(key.to_upper(), key == key.to_lower())
		else:
			m.step(key)
	assert(m.won)

func check_chute(m, spring):
	if spring:
		assert(m.page == 17)
		m.switch()
		m.step("U")
		m.step("R") # 阿榆 sends the box across the upper chute.
	else:
		assert(m.stage == 1)
		m.step("L")
		m.step("L") # 小禾 approaches the rollers from the right.
	var before = m.history.duplicate(true)
	var state = m.state
	assert(before.size() == 2)
	m.step("R" if spring else "L")
	assert(m.message.contains("人走不过去"))
	assert(m.state == state and m.history == before)
	if Log.enabled():
		var event = m.attempt.events.back()
		assert(event.type == "bump_chute" and event.steps == 2 and event.time >= 0)
		assert(event.actor == ("阿榆" if spring else "小禾"))
		assert(m.attempt.moves_made == 2)
	else:
		assert(m.attempt.is_empty())

func run():
	assert(not Log.enabled())
	for path in [DUET, SPRING]:
		var off = await open_scene(path)
		off.step("D")
		off.restart()
		assert(off.attempt.is_empty())
		off.leave()
		await scene_changed
		await process_frame # The menu defers its initial grab_focus().
	assert(not FileAccess.file_exists(Log.PATH))

	Log.set_enabled(true)
	# Existing records have no event list, and export must not rewrite them.
	var old = Log.new_attempt(1,1,0)
	Log.finish(old, "left_unsolved")
	var prefix = Log.read_all()
	assert(not prefix.contains("chapter") and not prefix.contains("events"))
	var m = await open_scene(DUET)
	await create_timer(0.15).timeout
	m.step("L") # wall
	m.undo() # empty
	m.help()
	m.help() # pending
	m.step("R")
	m.change()
	m.undo()
	m.restart()
	play_route(m,Lamps.ROUTES[0],false)
	m.advance()
	assert(m.stage == 1 and Log.attempt_count() == 2)
	for i in range(1,6):
		play_route(m,Lamps.ROUTES[i],false)
		m.advance()
	await scene_changed
	await process_frame
	assert(Log.attempt_count() == 7)

	m = await open_scene(SPRING)
	m.open_page(12) # locked
	m.step("D",true) # no box behind
	m.hint()
	m.hint()
	m.step("R",true)
	m.undo()
	m.restart()
	for i in m.Pages.ORDER:
		assert(m.page == i)
		play_route(m,Letters.ROUTES[i],true)
		if i == 0:
			m.open_mail()
			m.close_mail()
			m.undo()
			m.step("R",true)
		m.advance()
	assert(m.ending and Log.attempt_count() == 25)
	m.leave()
	await scene_changed
	await process_frame
	m = await open_scene(SPRING)
	assert(m.ending and m.attempt.is_empty() and Log.attempt_count() == 25)
	m.restart()
	assert(m.page == 17 and not m.ending)
	check_chute(m, true)
	m.open_page(0)
	m.leave()
	await scene_changed
	await process_frame
	m = await open_scene(DUET)
	m.start(1)
	check_chute(m, false)
	m.queue_free() # close without using the menu
	await process_frame
	assert(Log.attempt_count() == 29)
	var contents = Log.read_all()
	assert(contents.begins_with(prefix))
	var rows = []
	for line in contents.split("\n",false):
		rows.append(JSON.parse_string(line))
	for i in 24:
		var row = rows[i+1]
		var lamps = i < 6
		var id = i if lamps else Letters.Pages.ORDER[i-6]
		assert(row.chapter == ("两盏灯" if lamps else "春日笺"))
		assert(row.level_number == id+1 and row.level == id+1)
		assert(row.position == (i+1 if lamps else i-5))
		assert(row.solved and row.events.front().type == "enter" and row.events.back().type == "leave")
		assert(row.solve_moves == (Lamps.ROUTES[id].length() if lamps else Letters.ROUTES[id].replace("X","").length()))
		assert(row.restarts == int(i in [0,6]))
		for event in row.events:
			if event.type == "move":
				assert(event.actor in ["小禾","阿榆"] and event.direction in ["L","R","U","D"])
				assert(event.action in ["walk","push","pull","slide"])
	var lamp = rows[1]
	assert(lamp.events[1].time > lamp.events[0].time)
	timeline(lamp,["enter","hint","move","switch","undo","restart","move","switch","move","win","leave"],
		[0,0,1,2,1,0,1,2,3,3,3])
	assert(lamp.events[2].action == "push" and lamp.events[8].action == "slide")
	assert(lamp.moves_made == 3 and lamp.undos == 1 and lamp.hint_at.size() == 1)
	var letter = rows[7]
	timeline(letter,["enter","hint","move","undo","restart","move","move","win","undo","move","win","leave"],
		[0,0,1,0,0,1,2,2,1,2,2,2])
	assert(letter.pulls_used == 4 and letter.solve_at == letter.events[7].time)
	var relay = rows[19]
	timeline(relay,["enter","move","move","switch","move","switch","move","win","leave"],
		[0,1,2,2,3,3,4,4,4])
	assert(relay.events[1].action == "walk" and relay.events[4].actor == "阿榆")
	assert(relay.events[6].action == "pull" and relay.events[6].direction == "U")
	assert(rows[24].end == "win_then_ending")
	timeline(rows[25], ["enter","switch","move","move","bump_chute","leave"], [0,0,1,2,2,2])
	timeline(rows[28], ["enter","move","move","bump_chute","leave"], [0,1,2,2,2])
	assert(rows[26].end == "left_unsolved" and rows[28].end == "closed_unsolved")
	assert(FileAccess.get_file_as_string(Log.export_copy()) == contents)
	Log.set_enabled(false)
	m = await open_scene(DUET)
	m.restart()
	m.start(1)
	check_chute(m, false)
	m.leave()
	await scene_changed
	await process_frame
	m = await open_scene(SPRING)
	m.restart()
	check_chute(m, true)
	m.leave()
	await scene_changed
	await process_frame
	assert(Log.read_all() == contents)
	await create_timer(0.8).timeout
	print("CHAPTER PLAYTEST TESTS PASSED")
	root.get_node("GameState").request_quit()
