extends SceneTree

const Garden = preload("res://spring/garden.gd")
const Pages = preload("res://spring/pages.gd")
# Lowercase is pull. X switches the active partner and never adds a step.
const ROUTES = [
	"rr",
	"LrrULu",
	"LLLLrrrDLUU",
	"RRlllLURRDDRDr",
	"LUrULDLDRRRRLDRRULURDRU",
	"LLUUUDRRRUULLrrDRRURDDLDll",
	"R",
	"RULUUR",
	"RRDDLRRU",
	"LLLDLLUURRURD",
	"RRRRURDLLLLDLDR",
	"UURLULLDRRRDRRUULUR",
	"LDXRXu",
	"RRDDXLURXULu",
	"DXDRXdRUrDXLDDR",
	"XLURLUURXUDDLDl",
	"DDDXURXUURUrDLURXLUUR",
	"RXDRXUlURUXLUURXDDLUd",
]

func _initialize():
	call_deferred("run")

func solve(model, current, pull=true, slide=true):
	var search = Garden.Search.new(model,current)
	search.can_pull = pull
	search.can_slide = slide
	while not search.done:
		search.run(50000)
	return search.answer

func check_controls(m):
	for a in m.get_children():
		if not a is Control or not a.visible:
			continue
		assert(Rect2(0,0,1152,720).encloses(a.get_rect()))
		for b in m.get_children():
			if b is Control and a != b and b.visible:
				assert(not a.get_rect().intersects(b.get_rect()))

func press(code, shift = false):
	for down in [true,false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = down
		root.push_input(event)
		await process_frame

func run():
	var scene = load("res://spring/book.tscn")
	change_scene_to_file("res://main_menu.tscn")
	await scene_changed
	await process_frame
	var chapters = current_scene.menu_choices.get_child(2)
	chapters.get_child(2).grab_focus()
	await press(KEY_RIGHT)
	assert(root.gui_get_focus_owner().text == "春日笺")
	await press(KEY_LEFT)
	assert(root.gui_get_focus_owner().text == "两盏灯")
	await press(KEY_RIGHT)
	await press(KEY_ENTER)
	await process_frame
	var m = current_scene
	assert(m.page == 0 and m.count_pages() == 0)
	m.visit(2)
	assert(m.page == 0 and not m.unlocked(12))
	m.open_mail()
	assert(m.letter_index == -1)
	m.hint()
	m.toggle()
	assert(m.search == null)
	m.step("L")
	assert(m.history.is_empty() and m.armed)
	m.restart()
	var moves = []
	moves.resize(18)
	for i in Pages.ORDER:
		assert(root.get_node("MusicService").cue == i)
		assert(m.page == i and m.place == Pages.place_for(i))
		assert(m.garden.board.length() == 63 and m.garden.goals.size() in [1,2])
		assert((m.state.x >= 0) == (i < 6 or i >= 12))
		assert((m.state.y >= 0) == (i >= 6))
		check_controls(m)
		if i >= 12:
			assert(m.count_pages(12) == 12)
			assert(not m.unlocked(i+1))
			assert(solve(m.garden,m.state,true,false).is_empty())
		if i < 6 or i >= 12:
			assert(solve(m.garden,m.state,false,true).is_empty())
		var length = ROUTES[i].replace("X","").length()
		moves[i] = length
		var first = solve(m.garden,m.state)
		assert(first.size() == 3 and first[2] == length)
		var input = ROUTES[i]
		for key in input:
			var before = [m.who,m.state,m.history.size()]
			if key == "X":
				m.switch()
				assert(m.who != before[0] and m.history.size() == before[2])
				continue
			if key == key.to_lower():
				m.toggle()
			m.step(key.to_upper())
			assert(m.history.size() == before[2]+1)
			m.undo()
			assert(before == [m.who,m.state,m.history.size()])
			if key == key.to_lower():
				m.toggle()
			m.step(key.to_upper())
		assert(m.won and m.best(i) == length and m.history.size() == length)
		check_controls(m)
		m.open_mail()
		assert(m.sent[m.letter_index] == i)
		check_controls(m)
		m.turn(1)
		m.turn(-1)
		assert(m.sent[m.letter_index] == i)
		m.close_mail()
		assert(m.won and m.best(i) == length)
		m.advance()
		await process_frame
	assert(m.ending and m.count_pages() == 18)
	assert(root.get_node("MusicService").cue == 18)
	check_controls(m)
	m.queue_free()
	await process_frame
	m = scene.instantiate()
	root.add_child(m)
	await process_frame
	assert(m.ending and m.count_pages() == 18)
	assert(root.get_node("MusicService").cue == 18)
	m.open_page(0)
	m.hint()
	while m.search != null:
		m._process(0.01)
	assert(m.message.contains("Shift + →") and not m.message.contains("空格"))
	await press(KEY_DOWN, true) # Free destination with no box behind.
	assert(m.state == m.garden.start and m.history.is_empty() and not m.armed)
	assert(m.message.contains("回拉未发动"))
	await press(KEY_RIGHT, true)
	assert(m.history.size() == 1 and not m.armed)
	await press(KEY_D, true)
	assert(m.won and m.history.size() == 2)
	await press(KEY_Z)
	await press(KEY_RIGHT)
	assert(not m.won and m.state.z == m.garden.start.z+1)
	m.restart()
	await press(KEY_SPACE)
	assert(m.armed)
	await press(KEY_RIGHT)
	assert(not m.armed and m.state.z == m.garden.start.z+1)
	m.restart()
	# A box behind Xiaohe, a hedge in front. Pull must not create history.
	m.state.z = m.state.x+9
	var blocked = m.state
	await press(KEY_UP, true)
	assert(m.message.contains("回拉未发动") and m.state == blocked and m.history.is_empty())
	m.open_page(6)
	await press(KEY_RIGHT, true)
	assert(m.won and m.who == 1)
	m.open_page(12)
	m.step("L")
	m.step("D")
	m.step("D")
	var before_chute = m.state
	await press(KEY_LEFT)
	assert(m.state == before_chute and m.message.contains("木槽"))
	m.undo()
	m.hint()
	while m.search != null:
		m._process(0.01)
	assert(m.message.contains("阿榆"))
	await press(KEY_Q)
	assert(m.who == 1 and m.history.size() == 2)
	m.step("R")
	assert(m.state.z == before_chute.z+3)
	var after_slide = m.state
	m.step("R")
	assert(m.state == after_slide and m.message.contains("木槽"))
	m.switch()
	m.toggle()
	m.open_mail()
	m.close_mail()
	assert(m.armed and m.history.size() == 3)
	m.step("U")
	assert(m.won and m.history.size()==4)
	m.queue_free()
	await process_frame
	await create_timer(0.8).timeout # Allow the final 600 ms chime to finish.
	print("Spring letters shortest displacements ",moves)
	print("SPRING TESTS PASSED")
	root.get_node("GameState").request_quit()
