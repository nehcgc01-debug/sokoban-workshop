extends SceneTree

const Rules = preload("res://duet/rules.gd")
const ROUTES = ["RXR","XR","LDDXR","XRXUU","DXLURLDDXDDXR","RRDDXDDRLDDRULUR"]
func _initialize(): call_deferred("run")

# Search beyond the first win. Remember the first lamp even if its crate
# moves away later, so two histories that reach the same board stay distinct.
func winning_orders(model: Rules, allow_brake := true, solo := -1) -> Dictionary:
	var start = [model.initial, maxi(solo, 0), -1]
	var queue = [start]
	var distance = {start: 0}
	var wins = {}
	var cursor = 0
	while cursor < queue.size():
		var row = queue[cursor]
		cursor += 1
		var state: Vector4i = row[0]
		var who: int = row[1]
		for d in Rules.DELTA:
			var after = state
			var active = who
			var first: int = row[2]
			if d == 0:
				if solo >= 0:
					continue
				active = 1 - who
			else:
				after = model.move(state, who, d)
				if after == state:
					continue
				# A brake is a successful slide ending immediately before
				# the other crate, not a wall stop or a failed push.
				var brake = who == 1 and (
					(after.z != state.z and after.z + d == state.w) or
					(after.w != state.w and after.w + d == state.z))
				if brake and not allow_brake:
					continue
				if first == -1:
					for goal in model.goals:
						if goal == after.z or goal == after.w:
							first = goal
				if model.complete(after):
					assert(brake and first == after[3 if after.z != state.z else 2],
						"The first lit crate must stop the last slide")
					if first not in wins:
						wins[first] = distance[row] + 1
					continue
			var next = [after, active, first]
			if next not in distance:
				distance[next] = distance[row] + 1
				queue.append(next)
	return wins

func check_final_night():
	var model = Rules.new(5)
	assert(Rules.MAPS[5].size() == 7 and model.board.count("$") == 2)
	for line in Rules.MAPS[5]:
		assert(line.length() == 9)
	assert(model.goals == [32, 33])
	var orders = winning_orders(model)
	assert(orders.size() == 1 and orders.has(33), "Only the right lamp can be lit first")
	assert(orders[33] == ROUTES[5].length() and orders[33] > ROUTES[4].length())
	assert(winning_orders(model, false).is_empty(), "Crate braking must be necessary")
	assert(winning_orders(model, true, 0).is_empty(), "Xiaohe alone must not win")
	assert(winning_orders(model, true, 1).is_empty(), "Ayu alone must not win")
	print("Relay 6 BFS: right first only, no solution without crate braking or with either heroine alone")

func run():
	check_final_night()
	var scene = load("res://duet/game.tscn")
	var m = scene.instantiate()
	root.add_child(m)
	await process_frame
	for code in [KEY_SPACE, KEY_Q]:
		for down in [true, false]:
			var e = InputEventKey.new()
			e.keycode = code
			e.pressed = down
			root.push_input(e)
			await process_frame
		assert(not m.armed and m.state == m.model.initial)
		assert(m.who == int(code == KEY_Q) and m.history.size() == m.who)
	for i in 6:
		m.start(i)
		var route = ROUTES[i]
		var visits = 0
		for key in route:
			var search = Rules.Search.new(m.model,m.state,m.who)
			while not search.finished:
				search.run(50000)
			visits += search.cursor
			assert(search.answer >= 0 and Rules.KEYS[search.answer] == key)
			var before = [m.state,m.who,m.faces.duplicate()]
			act(m,key)
			m.undo()
			assert(before == [m.state,m.who,m.faces])
			act(m,key)
		assert(m.won and m.best(i) == route.length())
		print("Relay ",i+1," shortest actions ",route.length()," positions examined ",visits)
		await process_frame
	assert(m.completed == 6)
	# The wrong first lamp is reachable, but not recoverable.
	m.start(5)
	for key in "RDDXDDR":
		act(m,key)
	assert(m.state.z == 32 and not m.won)
	m.help()
	while m.search != null:
		m._process(0.01)
	assert(m.message.contains("无解"))
	m.start(2)
	m.help()
	m.change()
	assert(m.search == null)
	m.step("R")
	assert(m.state.z == 34)
	m.help()
	while m.search != null:
		m._process(0.01)
	assert(m.message.contains("无解"))
	m.undo()
	m.undo()
	assert(m.state == m.model.initial and not m.won)
	m.start(1)
	m.step("L")
	assert(m.who == 0)
	m.change()
	m.step("R")
	assert(not m.won)
	m.step("R")
	assert(m.state.y == 30)
	m.queue_free()
	await process_frame
	m = scene.instantiate()
	root.add_child(m)
	await process_frame
	assert(m.completed == 6 and m.best(5) == 16)
	m.queue_free()
	await process_frame
	print("DUET TESTS PASSED")
	root.get_node("GameState").request_quit()

func act(m,key):
	if key == "X":
		m.change()
	else:
		m.step(key)
