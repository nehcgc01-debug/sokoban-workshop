extends SceneTree

const Rules = preload("res://duet/rules.gd")
const ROUTES = ["RXR","XR","LDDXR","XRXUU","DXLURLDDXDDXR","UXLURLDDXDLURDDXR"]
func _initialize(): call_deferred("run")

func run():
	var scene = load("res://duet/game.tscn")
	var m = scene.instantiate()
	root.add_child(m)
	await process_frame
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
	assert(m.completed == 6 and m.best(5) == 17)
	m.queue_free()
	await process_frame
	print("DUET TESTS PASSED")
	root.get_node("GameState").request_quit()

func act(m,key):
	if key == "X":
		m.change()
	else:
		m.step(key)
