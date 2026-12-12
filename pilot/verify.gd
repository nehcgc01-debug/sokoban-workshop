extends SceneTree
func _initialize():
	call_deferred("run")

func run():
	var m = load("res://pilot/visit.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.start(9)
	m.change()
	assert(m.stage == 8 and m.suit == 2 and m.best(8) == 0)
	play(m,m.puzzle()[1])
	assert(m.won and m.best(8) == 13)
	m.advance()
	assert(m.has_coat and m.suit == 3)
	play(m,m.puzzle()[1])
	assert(m.won and m.best(9) == 3)
	m.start(8)
	assert(m.suit == 2 and m.energy == 2)
	play(m,"uLURRLLU")
	m.change()
	play(m,"r")
	assert(m.won and m.best(8) == 9 and m.events[-2][2] == "slide_5")
	m.undo()
	assert(m.energy == 1 and m.suit == 3)
	play(m,"r")
	assert(m.won)
	print("PILOT CHECK PASSED ",m.events)
	m.queue_free()
	root.get_node("GameState").request_quit()

func play(m,route):
	for k in route:
		if k == k.to_lower():
			m.toggle()
		m.step(k.to_upper())
