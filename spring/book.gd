extends Control

const Garden = preload("res://spring/garden.gd")
const Playtest = preload("res://playtest_log.gd")
var attempt := {}
const Pages = preload("res://spring/pages.gd")
const Painter = preload("res://spring/paint.gd")
const SAVE = "user://spring_letters.cfg"
const NAMES = ["小禾","阿榆","同行"]
const ARROWS = {"R":"向右 →","L":"向左 ←","U":"向上 ↑","D":"向下 ↓"}
const KEYS = {KEY_UP:"U", KEY_W:"U", KEY_DOWN:"D", KEY_S:"D", KEY_LEFT:"L",
	KEY_A:"L", KEY_RIGHT:"R", KEY_D:"R"}
var records = ConfigFile.new()
var save_ok = true
var page = 0
var place = 0
var garden
var state: Vector4i
var who = 0
var history = []
var armed = false
var won = false
var sparkle = 0.0
var ending = false
var message = ""
var search
var time = 0.0
var motion = 1.0
var duration = 0.2
var drag = Vector2.ZERO
var tabs = []
var numbers = []
var actions = []
var back: Button
var forward: Button
var painter = Painter.new()
var actor = preload("res://spring/actor.gd").new()
var mailbox = []
var letter_index = -1
var sent = []

func _exit_tree():
	Playtest.finish_chapter(attempt, history.size(), "closed")
	if MusicService.is_inside_tree():
		MusicService.select_letter(-1)

func _ready():
	actor.attach(self)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	save_ok = records.load(SAVE) in [OK,ERR_FILE_NOT_FOUND]
	for i in 3:
		tabs.append(button(NAMES[i], 726+i*133, 25, 125, visit.bind(i)))
	for i in 6:
		numbers.append(button("", 726+i*66, 73, 60, choose.bind(i)))
	actions = [
		button("",31,610,206,toggle),
		button("提示 H",247,610,135,hint),
		button("撤销 Z",392,610,135,undo),
		button("重来 R",537,610,153,restart),
		button("",748,548,345,switch)
	]
	back = button("工坊  Esc",748,623,148,leave)
	forward = button("",905,623,188,advance)
	mailbox = [
		button("← 上一封",62,606,168,turn.bind(-1)),
		button("下一封 →",243,606,168,turn.bind(1)),
		button("合上信匣  Esc",426,606,208,close_mail)
	]
	var next = first_missing()
	if next == -1:
		# Keep the last board available for R without logging an unplayed visit.
		page = 17
		place = Pages.place_for(page)
		garden = Garden.new(page)
		state = garden.start
		show_ending()
	else:
		open_page(next)

func button(title, x, y, w, callback):
	var b = Button.new()
	b.position = Vector2(x,y)
	b.text = title
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",18)
	b.pressed.connect(callback)
	add_child(b)
	b.set_meta("width",w)
	b.size = Vector2(w,41)
	return b

func best(i):
	return int(records.get_value("moves",str(i),0))

func count_pages(limit = 18):
	var total = 0
	for i in limit:
		if best(i) > 0:
			total += 1
	return total

func first_missing():
	for i in Pages.ORDER:
		if not best(i):
			return i
	return -1

func unlocked(i):
	if i < 0 or i >= 18:
		return false
	return i < 12 or count_pages(i) == i

func visit(chapter):
	var first = chapter * 6
	if not unlocked(first):
		message = "两人各寄出六封信，就能在星灯小院会合。"
		return
	for i in range(first,first+6):
		if not best(i):
			open_page(i)
			return
	open_page(first)

func choose(i):
	open_page(page - page%6 + i)

func open_page(i):
	if not unlocked(i):
		message = "先把前面的信送到吧。"
		return
	Playtest.finish_chapter(attempt, history.size(), "next")
	page = i
	place = Pages.place_for(page)
	garden = Garden.new(page)
	reset_board()
	attempt = Playtest.new_chapter_attempt("春日笺", page+1, Pages.ORDER.find(page)+1)

func restart():
	if ending:
		open_page(page)
		return
	reset_board()
	Playtest.record_event(attempt, "restart", 0)

func reset_board():
	actor.reset()
	MusicService.select_letter(page)
	drag = Vector2.ZERO
	ending = false
	state = garden.start
	who = int(state.x < 0)
	won = false
	motion = 1.0
	history.clear()
	refresh()

func refresh():
	for b in mailbox:
		b.visible = false
	search = null
	armed = false
	message = ""
	for i in 3:
		tabs[i].text = "同行 · 未开" if i == 2 and not unlocked(12) else NAMES[i]
		painter.style(tabs[i],place,page/6 == i)
	for i in 6:
		var index = page - page%6 + i
		numbers[i].text = ("✓ " if best(index) else "") + str(i+1)
		numbers[i].disabled = not unlocked(index)
		painter.style(numbers[i],place,i == page%6)
	for b in actions:
		b.visible = not ending
		b.disabled = won
		painter.style(b,place,false)
	actions[0].text = "回拉  空格" if who == 0 else "远推 · 碰阻才停"
	actions[0].disabled = won or who == 1
	actions[2].disabled = history.is_empty()
	actions[3].disabled = false
	actions[4].visible = page >= 12 and not won and not ending
	actions[4].text = "换到%s   Q   ·   不计步" % NAMES[1-who]
	painter.style(back,place,false)
	painter.style(forward,place,true)
	forward.disabled = count_pages() == 0
	forward.text = "信匣  B"
	if ending:
		forward.text = "翻阅信笺  ↵"
	elif won:
		forward.text = "看尾声  ↵" if first_missing() < 0 else "下一封  ↵"
	elif count_pages() == 18:
		forward.text = "看尾声  ↵"

func toggle():
	if ending or won or who != 0:
		return
	armed = not armed
	search = null
	message = "往远离箱子的方向走一步，拉动背后的箱子。" if armed else ""
	actions[0].text = "取消回拉  空格" if armed else "回拉  空格"
	painter.style(actions[0],place,armed)

func switch():
	if page < 12 or won or ending:
		return
	who = 1-who
	Playtest.record_event(attempt, "switch", history.size())
	motion = 1.0
	refresh()

func wants_pull(shift_pull):
	return who == 0 and (armed or shift_pull)

func step(key, shift_pull = false):
	if won or ending:
		return
	var pulling = wants_pull(shift_pull)
	var next = garden.move(state,who,key.to_lower() if pulling else key)
	search = null
	if next == state:
		if pulling:
			if key in ["L","R"]:
				actor.facing[who] = -Garden.DIR[key]
			message = "回拉未发动：身后需要一个箱子，前方需要一个空格。"
		elif garden.board[state[who]+Garden.DIR[key]] == "=":
			message = "木槽只运箱子，人走不过去。"
			Playtest.record_event(attempt, "bump_chute", history.size(), {"actor": NAMES[who]})
		else:
			message = "这边走不通，试试别的方向。"
		return
	history.append([state,who,actor.facing.duplicate()])
	var pushing = state.z != next.z or state.w != next.w
	actor.start(who,key,pulling,pushing)
	duration = 0.32 if pushing else 0.29
	for slot in [2,3]:
		if next[slot] != state[slot]:
			duration += 0.05 * painter.cell(next[slot]).distance_to(painter.cell(state[slot])) / 90.0
			if not garden.solved(next):
				AudioService.play_effect("goal" if next[slot] in garden.goals else "push")
	Playtest.record_move(attempt, history.size(), who, key, pushing, pulling)
	state = next
	motion = 0.0
	won = garden.solved(state)
	if won:
		Playtest.record_event(attempt, "win", history.size())
		sparkle = 0.0
		AudioService.play_effect("win")
		if not best(page) or history.size() < best(page):
			records.set_value("moves",str(page),history.size())
			if save_ok and records.save(SAVE) != OK:
				save_ok = false
	refresh()

func undo():
	if ending or history.is_empty():
		return
	var prev = history.pop_back()
	Playtest.record_event(attempt, "undo", history.size())
	state = prev[0]
	who = prev[1]
	actor.facing = prev[2]
	actor.idle[who] = 0.0
	won = false
	motion = 1.0
	refresh()

func hint():
	if won or ending or search != null:
		return
	refresh()
	search = Garden.Search.new(garden,state)
	Playtest.record_event(attempt, "hint", history.size())
	message = "在信纸上试走几步……"

func _process(delta):
	time += delta
	for id in 2:
		actor.idle[id] += delta
	if won and motion >= 1:
		sparkle = minf(sparkle+delta*0.8,1.0)
	motion = minf(1.0,motion+delta/duration)
	if search != null:
		search.run(3500)
		if search.done:
			var result = search.answer
			if result.is_empty():
				message = "现在的摆法无解。按 Z 撤销，或按 R 重来。"
			elif result[0] != who:
				message = "先按 Q 换到%s，再按 H 看下一步。" % NAMES[result[0]]
			else:
				var key = result[1]
				message = "下一步   " + ("按住 Shift + %s 回拉" % ARROWS[key.to_upper()].right(1) if key == key.to_lower() else ARROWS[key])
			search = null
	queue_redraw()

func advance():
	if ending:
		open_mail()
	elif first_missing() == -1:
		show_ending()
	elif won:
		open_page(first_missing())
	else:
		open_mail()

func open_mail():
	sent.clear()
	for i in Pages.ORDER:
		if best(i):
			sent.append(i)
	if sent.is_empty():
		message = "第一封信寄出后就能翻阅了。"
		return
	drag = Vector2.ZERO
	for b in tabs + numbers + actions + [back,forward]:
		b.hide()
	letter_index = sent.find(page)
	if letter_index < 0:
		letter_index = sent.size()-1
	turn(0)

func turn(d):
	letter_index = posmod(letter_index + d,sent.size())
	var n = Pages.place_for(sent[letter_index])
	for b in mailbox:
		b.show()
		painter.style(b,n,b == mailbox[2])
	mailbox[0].disabled = sent.size() == 1
	mailbox[1].disabled = sent.size() == 1

func close_mail():
	letter_index = -1
	for b in tabs + numbers + [back,forward]:
		b.show()
	var had_pull = armed
	refresh()
	if had_pull:
		toggle()

func show_ending():
	Playtest.finish_chapter(attempt, history.size(), "ending")
	ending = true
	MusicService.select_letter(18)
	refresh()

func leave():
	Playtest.finish_chapter(attempt, history.size(), "menu")
	get_tree().change_scene_to_file("res://main_menu.tscn")

func _unhandled_key_input(e):
	if not e.pressed or e.echo:
		return
	if letter_index >= 0:
		match e.keycode:
			KEY_B, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER: close_mail()
			KEY_LEFT, KEY_A: turn(-1)
			KEY_RIGHT, KEY_D: turn(1)
		return
	if e.keycode in KEYS:
		step(KEYS[e.keycode], e.shift_pressed)
		return
	match e.keycode:
		KEY_B: open_mail()
		KEY_SPACE: toggle()
		KEY_Q: switch()
		KEY_H: hint()
		KEY_R: restart()
		KEY_Z: undo()
		KEY_ESCAPE: leave()
		KEY_ENTER,KEY_KP_ENTER: advance()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6: choose(e.keycode-KEY_1)
		KEY_BRACKETLEFT: visit((page/6+2)%3)
		KEY_BRACKETRIGHT: visit((page/6+1)%3)

func _gui_input(e):
	if letter_index >= 0 or ending or won or not e is InputEventMouseButton or e.button_index != MOUSE_BUTTON_LEFT:
		return
	if e.pressed:
		if page >= 12 and (painter.cell(state[1-who]).distance_to(e.position)<36 or Rect2(724+195*(1-who),122,195,280).has_point(e.position)):
			switch()
			drag = Vector2.ZERO
		elif Rect2(40,140,640,450).has_point(e.position):
			drag = e.position
	elif drag != Vector2.ZERO:
		var diff = e.position - drag
		drag = Vector2.ZERO
		if diff.length()>16:
			if abs(diff.x)>abs(diff.y):
				step("R" if diff.x>0 else "L")
			else:
				step("D" if diff.y>0 else "U")

func _draw():
	painter.paint(self)
