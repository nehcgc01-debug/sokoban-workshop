extends "res://seasons.gd"
const Rules = preload("res://duet/rules.gd")
const Playtest = preload("res://playtest_log.gd")
var attempt := {}
const AYU = preload("res://art/ayu.png")
const SHOP = preload("res://art/lantern_shop.png")
const FILE = "user://duet.cfg"
const HUES = ["93e1d1","ffc270"]
const AYU_EDGE = [8,427,902,1332,1769]
var model
var state: Vector4i
var who = 0
var faces = [1,-1]
var search
var duration = 0.15
var completed = 0

func initial_stage():
	var err = records.load(FILE)
	if err not in [OK,ERR_FILE_NOT_FOUND]:
		warning = "无法读取进度，本局只在内存中记录"
	for i in Rules.MAPS.size():
		if best(i):
			completed += 1
	while stage < Rules.MAPS.size()-1 and best(stage):
		stage += 1

func build_controls():
	for i in 6:
		button(str(i+1),717+65*i,58,55,start.bind(i))
	button("",716,425,382,change)
	button("提示 H",716,482,118,help)
	button("撤销 Z",848,482,118,undo)
	button("重来 R",980,482,118,restart)
	button("返回工坊",716,630,164,leave)
	button("下一盏  ↵",890,630,208,advance)

func start(index):
	Playtest.finish_chapter(attempt, history.size(), "next")
	stage = index
	model = Rules.new(index)
	reset_board()
	attempt = Playtest.new_chapter_attempt("两盏灯", stage+1, stage+1)

func restart():
	reset_board()
	Playtest.record_event(attempt, "restart", 0)

func reset_board():
	history.clear()
	state = model.initial
	faces = [1,1]
	who = 0
	motion = 1.0
	won = false
	refresh()

func refresh():
	search = null
	message = ""
	for i in 6:
		controls[i].disabled = stage == i
		controls[i].add_theme_color_override("font_disabled_color",Color.WHITE)
		controls[i].add_theme_color_override("font_color",Color("ffcf75" if best(i) else "c4ccbe"))
	controls[6].text = "切换到阿榆    Q" if who == 0 else "切换到小禾    Q"
	controls[6].disabled = won
	controls[7].disabled = won
	controls[8].disabled = history.is_empty()
	controls[11].visible = won
	controls[11].text = "下一盏  ↵" if completed != 6 else "一起收工  ↵"

func leave():
	Playtest.finish_chapter(attempt, history.size(), "menu")
	super.leave()

func _exit_tree():
	Playtest.finish_chapter(attempt, history.size(), "closed")

func advance():
	if not won:
		return
	for offset in range(1,7):
		var i = (stage+offset)%6
		if not best(i):
			start(i)
			return
	leave()

func change():
	if won:
		return
	history.append([state,who,faces.duplicate()])
	who = 1-who
	Playtest.record_event(attempt, "switch", history.size())
	motion = 1.0
	refresh()

func step(key):
	if won:
		return
	var next = model.move(state,who,DIR[key])
	if next == state:
		if model.board[state[who]+DIR[key]] == "=":
			message = "滚轴只运箱子，人走不过去。"
			Playtest.record_event(attempt, "bump_chute", history.size(), {"actor": "小禾" if who == 0 else "阿榆"})
		else:
			message = "这里过不去，换个方向试试。"
		search = null
		return
	history.append([state,who,faces.duplicate()])
	if key in ["R","L"]:
		faces[who] = 1 if key == "R" else -1
	duration = 0.14
	motion = 0
	for slot in [2,3]:
		if next[slot] != state[slot]:
			duration += 0.045 * cell(next[slot]).distance_to(cell(state[slot])) / 72
			if not model.complete(next):
				AudioService.play_effect("goal" if next[slot] in model.goals else "push")
	Playtest.record_move(attempt, history.size(), who, key, state.z != next.z or state.w != next.w)
	state = next
	won = model.complete(state)
	if won:
		Playtest.record_event(attempt, "win", history.size())
		AudioService.play_effect("win")
		if not best(stage):
			completed += 1
		if not best(stage) or history.size() < best(stage):
			records.set_value("steps",str(stage),history.size())
			if warning.is_empty() and records.save(FILE) != OK:
				warning = "无法写入，本次成绩仅临时保留"
	refresh()

func undo():
	if history.is_empty():
		return
	var prev = history.pop_back()
	Playtest.record_event(attempt, "undo", history.size())
	state = prev[0]
	who = prev[1]
	faces = prev[2]
	motion = 1.0
	won = false
	refresh()

func help():
	if won or search != null:
		return
	search = Rules.Search.new(model,state,who)
	Playtest.record_event(attempt, "hint", history.size())
	message = "正在找下一步…"

func _process(delta):
	clock += delta
	motion = minf(1,motion+delta/duration)
	if search != null:
		search.run(3500)
		if search.finished:
			if search.answer < 0:
				message = "当前摆法无解，按 Z 撤销或 R 重来。"
			else:
				message = "下一步  " + ["向右  →","向左  ←","向上  ↑","向下  ↓","按 Q 换人"][search.answer]
			search = null
	queue_redraw()

func _unhandled_key_input(e):
	if not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6: start(e.keycode-KEY_1)
		KEY_BRACKETLEFT: start((stage+5)%6)
		KEY_BRACKETRIGHT: start((stage+1)%6)
		KEY_SPACE: return # Do not inherit the seasonal ability shortcut.
		_: super._unhandled_key_input(e)

func _gui_input(e):
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
		var other = Rect2(725+194*(1-who),115,188,298)
		if other.has_point(e.position) or cell(state[1-who]).distance_to(e.position) <= 32:
			drag = Vector2.ZERO
			change()
			return
	super._gui_input(e)

func heroine(id, pos, height, push, walk):
	var happy = won and motion >= 1
	if id == 0:
		actor.paint(self,pos,height,0,clock,faces[0],walk,push,happy)
		return
	var pose = 2 if happy else (1 if push else (3 if fmod(clock+1.7,4.5)<0.15 else 0))
	var region = Rect2(AYU_EDGE[pose],0,AYU_EDGE[pose+1]-AYU_EDGE[pose],887)
	var size = region.size*(height/887.0)
	var lift = sin(clock*2.8)*0.007 + walk*0.04
	if happy:
		lift += maxf(0,sin(clock*4.2))*0.025
	draw_set_transform(pos,0,Vector2(1,0.25))
	draw_circle(Vector2(0,height*1.92),height*0.19,Color("130c1a77"))
	draw_set_transform(pos-Vector2(0,lift*height),0,Vector2(faces[1] if push else 1,1))
	draw_texture_rect_region(AYU,Rect2(-size/2,size),region)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func lamp(p, lit):
	var hue = Color("ffcf6e" if lit else "79664c")
	if lit:
		draw_circle(p,18+sin(clock*3),Color("ffc76830"))
	draw_arc(p-Vector2(0,8),4,PI,TAU,12,hue,1.5,true)
	rect(p-Vector2(6,6),12,14,hue)
	rect(p-Vector2(4,4),8,10,"fff4b4" if lit else "443d38")
	for y in [-8,8]:
		rect(p+Vector2(-8,y),16,2,"e2a752" if lit else "947553")

func _draw():
	draw_texture_rect(SHOP,Rect2(0,0,1152,720),false)
	rect(Vector2.ZERO,1152,720,"100f2277")
	panel(Rect2(27,24,681,670),"292127f7","c89358",18)
	panel(Rect2(36,33,663,652),"302621","75583a",13)
	panel(Rect2(714,19,403,674),"201b26f5","bc9158",15)
	ink(53,81,"两盏灯",34,"ffdb8e")
	ink(55,110,"河畔修灯铺    /    第 %02d 夜" % (stage+1),17)
	ink(326,85,Rules.NAMES[stage],24)
	for i in 6:
		lamp(Vector2(505+i*32,77),best(i)>0)
	for i in 63:
		var p = cell(i)
		var tile_type = model.board[i]
		var area = Rect2(p-Vector2(37,37),Vector2(74,74))
		if tile_type == "#":
			draw_texture_rect(WALL,area,false,Color("d1c9ee"))
		elif tile_type == "=":
			rect(p-Vector2(36,36),72,72,"302633")
			for j in range(-30,31,12):
				rect(p+Vector2(j-4,-29),9,58,"806445")
				rect(p+Vector2(j-3,-24),3,48,"c2a57c")
			for y in [-32,29]:
				rect(p+Vector2(-36,y),72,4,"eabf81")
		else:
			draw_texture_rect(PLANK,area,false,Color(1.31,1.3,1.32))
			if tile_type == ".":
				draw_circle(p,27,Color("694327"))
				draw_circle(p,22,Color("ffce62"))
				draw_circle(p,16,Color("6e4227"))
				lamp(p,true)
	var moving = motion<1 and history.size()>0
	var prev = history.back()[0] if moving else state
	var pushing = prev.z != state.z or prev.w != state.w
	var ease = 1.0-pow(1.0-motion,2)
	for slot in [2,3]:
		if state[slot] < 0:
			continue
		var p = cell(prev[slot]).lerp(cell(state[slot]),ease)
		var lit = state[slot] in model.goals and p.is_equal_approx(cell(state[slot]))
		if lit:
			draw_circle(p,34,Color("ffcf69"))
		draw_texture_rect(CRATE,Rect2(p-Vector2(36,36),Vector2(72,72)),false)
		draw_circle(p,13,Color("372e32"))
		lamp(p,lit)
	# Only draw previews for a push. Walking remains visually quiet.
	if not won and not moving:
		for d in Rules.DELTA.slice(0,4):
			var next = model.move(state,who,d)
			for slot in [2,3]:
				if next[slot] != state[slot]:
					draw_dashed_line(cell(state[slot]),cell(next[slot]),Color("fff6c8"),3,7)
					draw_arc(cell(next[slot]),11,0,TAU,32,Color.WHITE,3,true)
	for id in [1-who,who]:
		var pos = cell(prev[id]).lerp(cell(state[id]),ease)
		if id == who and not won:
			draw_arc(pos+Vector2(0,24),17,0,TAU,32,Color(HUES[id]),3)
		heroine(id,pos-Vector2(0,6),82.0,id==who and pushing,sin(motion*PI) if id==who else 0)
		if id == who and not won:
			var point = pos-Vector2(0,51+sin(clock*3)*2)
			draw_colored_polygon(PackedVector2Array([point,point+Vector2(-9,-10),point+Vector2(9,-10)]),Color(HUES[id]))
	ink(54,674,"行动  %d     最佳  %s" % [history.size(),str(best(stage)) if best(stage) else "—"],20)
	ink(369,674,"每次移动或换人记一次行动",17,"d7c9b5")
	ink(730,45,"修灯记录     %d / 6" % completed,18,"f7cc86")
	ink(925,45,"数字键 1–6 选关",16,"d7c9b5")
	draw_line(Vector2(729+65*stage,104),Vector2(775+65*stage,104),Color("ffda8e"),3)
	panel(Rect2(722,114,388,225),"483327","e1b268",6)
	draw_texture_rect(SHOP,Rect2(725,117,382,219),false)
	for id in 2:
		heroine(id,Vector2(827+174*id,226),196.0,id==who and pushing,0)
		var selected = who == id
		panel(Rect2(725+194*id,345,188,68),"3a3939" if selected else "231e27",HUES[id] if selected else "695742",8)
		ink(740+194*id,372,["小禾  ·  近推","阿榆  ·  远推"][id],19,HUES[id])
		ink(740+194*id,397,["每次推一格","碰到阻挡才停"][id],16)
	ink(728,560,Rules.LINES[stage][int(won)],18,"ffda97")
	var tip = ["把箱子送进金环，按 Q 换人。","滚轴只运箱子。伙伴能帮箱子停下。","阿榆的箱子会滑过金环。","小禾能接手，把箱子推向别处。","两条滚轴都能运货。","两座灯台，先点亮哪一座？"][stage]
	if won:
		tip = "六盏都亮了，阿榆也回工坊啦。" if completed == 6 else "点灯成功，按回车继续。"
	ink(728,592,warning if warning else (message if message else tip),17)
	ink(728,617,"方向键 / WASD / 滑动     ·     Esc 返回",16,"bfb8b2")
