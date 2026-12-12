extends Control

const PUZZLES = [
	["###########  # @ ##      $## #  #  ##   #.  ###  ## ###########", "DlURDDRDL"],
	["##########. #    ## $  @  ##   .  $## ## # ####     ###########", "RDlURRDLLULLLDLU"],
	["##########       ##$  ##  ##   . # ##@     .###$ # # ##########", "RuUrULDLDRRLLDRRRRR"],
	["##########  #  ####   #   ### $#   ####.#   ##     #@##########", "ULLDLLUuD"],
	["##########   #   ##    .$### #    @##   #  ### #.$   ##########", "LLUURDLDrLDLUDDL"],
	["##########   # # ## @$    ##. #    ##$### . ##   ## ###########", "RRDRuDLDRURDLLULLLDdU"],
	["########### ##   ### #    ###   #  ##  $$@ .## .# ## ##########", "lULLDRRRR"],
	["########## #   . #### #$  ##    $# ####  .  ### # # @##########", "LULuLLUURRDD"],
	["##########.     .##     # ##   #$  ## ###$  ####@    ##########", "RRuuRRUULLLRRRDDLLULURRLLLL"],
	["###########  #   ###  $ . ##      ###@   # ####    # ##########", "RRUUr"],
	["##########  .  $ ## #$@   ##   #   ###    # ##  . # ###########", "ULdRRRRULLL"],
	["########## # #  ###  #  $ ## @.    ##  ## $###.      ##########", "RRRUURDRDLlDDRUURULULDDDRDl"],
]
const PLACES = ["春 · 山间苗圃","夏 · 潮汐码头","秋 · 风车谷仓","冬 · 松林驿站"]
const CLOTHES = ["园丁围裙","水手短衫","背带工装","针织斗篷"]
const ACTIONS = ["退一步，拉动身后的箱子","跨过面前一只箱子","把相邻两箱一起推一格","滑推至金环或障碍前"]
const TINT = ["97d59a","79d9ec","ffb865","c4bcff"]
const SKY = ["203e36","14384b","492f2a","282d4c"]
const SCENERY = preload("res://art/season_scenery.png")
const WALL = preload("res://art/wall.svg")
const PLANK = preload("res://art/floor.svg")
const CRATE = preload("res://art/crate.svg")
const NOTES = [
	["第一盆薄荷","你留的那枝薄荷，今天冒芽了。"],
	["留给燕子的窗","挪开花盆，燕子又飞了回来。"],
	["去海边的种子","带一包种子去吧，给海边的她。"],
	["栈桥上的客人","海风有点咸，薄荷倒长得很好。"],
	["借一把小桨","桨放在桥头，回来时记得系船。"],
	["最后一班渡船","晒干的薄荷，替我捎给磨坊吧。"],
	["谷仓的双扇门","门一开，麦香就跑到了街上。"],
	["磨坊的下午茶","新麦饼配薄荷茶，你也尝一块。"],
	["雪前的行李","多装一袋面粉，山上要落雪了。"],
	["松林里的脚印","雪地里那两行脚印，是来接你的。"],
	["炉边的空位","手套放炉边烘着，别急着走。"],
	["寄回山间","围裙口袋里，一粒种子等着春天。"]
]
const DIR = {"U":-9,"D":9,"L":-1,"R":1}
const SAVE = "user://seasons.cfg"
var records = ConfigFile.new()
var stage = 0
var season = 0
var suit = 0
var energy = 1
var armed = false
var won = false
var player = 0
var boxes = []
var history = []
var clock = 0.0
var motion = 1.0
var facing = 1
var message = ""
var warning = ""
var controls = []
var drag = Vector2.ZERO
var actor = preload("res://season_actor.gd").new()

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	initial_stage()
	build_controls()
	start(stage)

func initial_stage():
	var status = records.load(SAVE)
	if status != OK and status != ERR_FILE_NOT_FOUND:
		warning = "记录读取失败，本次仅临时保存"
	while stage < 11 and best(stage):
		stage += 1

func build_controls():
	for i in 4:
		button(["春","夏","秋","冬"][i], 716+i*98, 31, 90, visit.bind(i))
	for i in 3:
		button("",716+i*131,78,122,choose.bind(i))
	button("换装 Q",976,385,122,change)
	button("",716,466,382,toggle)
	button("提示 H",716,520,118,help)
	button("撤销 Z",848,520,118,undo)
	button("重来 R",980,520,118,restart)
	button("返回工坊",716,635,164,leave)
	button("下一站",890,635,208,advance)

func button(title,x,y,w,action):
	var b = Button.new()
	b.text = title
	b.position = Vector2(x+9,y)
	b.add_theme_font_size_override("font_size",18)
	for key in ["normal","disabled","hover","pressed"]:
		var style = b.get_theme_stylebox(key).duplicate()
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		style.content_margin_left = 8
		style.content_margin_right = 8
		b.add_theme_stylebox_override(key,style)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	add_child(b)
	b.size = Vector2(w,41)
	controls.append(b)

func best(i):
	return int(records.get_value("steps",str(i),0))

func visit(i):
	var first = i*3
	while first < i*3+2 and best(first):
		first += 1
	start(first)

func choose(i):
	start(season*3+i)

func start(index):
	stage = index
	season = floori(stage/3.0)
	suit = season
	restart()

func puzzle():
	return PUZZLES[stage]

func save_record():
	return records.save(SAVE)

func restart():
	player = puzzle()[0].find("@")
	boxes.clear()
	for i in 63:
		if tile(i) == "$":
			boxes.append(i)
	energy = 2 if stage%3 == 2 else 1
	history.clear()
	won = false
	motion = 1.0
	clear_action()

func clear_action():
	message = ""
	armed = false
	refresh()

func refresh():
	for i in 4:
		controls[i].add_theme_color_override("font_color",Color(TINT[i]) if i == season else Color("fff1d1"))
	for i in 3:
		controls[4+i].text = ("✓ " if best(season*3+i) else "") + "第%d站" % (i+1)
		controls[4+i].disabled = stage%3 == i
		controls[4+i].add_theme_color_override("font_disabled_color",Color(TINT[season]))
	controls[7].disabled = won
	controls[8].disabled = won or energy == 0
	controls[8].text = ("取消能力" if armed else "使用能力") + "  空格   ·   剩余 %d" % energy
	controls[9].disabled = won
	controls[10].disabled = history.is_empty()
	controls[13].visible = won
	controls[13].text = "回工坊  ↵" if stage == 11 else "下一站  ↵"

func change():
	if not won:
		suit = (suit+1)%4
		clear_action()

func toggle():
	if not won and energy:
		armed = not armed
		message = ""
		refresh()

func leave():
	get_tree().change_scene_to_file("res://main_menu.tscn")

func advance():
	if won:
		if stage == 11:
			leave()
		else:
			start(stage+1)

func tile(i):
	return puzzle()[0][i]

func empty(i):
	return tile(i) != "#" and i not in boxes

# Return a complete proposed turn. Failed actions never consume a charge.
func plan(d):
	var j = player+d
	var next = boxes.duplicate()
	if tile(j) == "#":
		return []
	if armed and suit == 0:
		if not empty(j) or player-d not in boxes:
			return []
		next[boxes.find(player-d)] = player
	elif j in boxes:
		var h = j+d
		if armed and suit == 2:
			if h not in boxes or not empty(h+d):
				return []
			next[boxes.find(j)] = h
			next[boxes.find(h)] = h+d
		elif not empty(h):
			return []
		elif armed and suit == 1:
			j = h
		else:
			if armed and suit == 3:
				while tile(h) != "." and empty(h+d):
					h += d
			next[boxes.find(j)] = h
	elif armed:
		return []
	return [j,next]

func step(key):
	if won:
		return
	var move = plan(DIR[key])
	if move.is_empty():
		message = "这里用不了，空格取消能力" if armed else "这边走不通，试试绕到另一侧"
		return
	history.append([player,boxes,energy,suit,key.to_lower() if armed else key])
	if armed:
		energy -= 1
	motion = 0.0
	if key in ["R","L"]:
		facing = 1 if key == "R" else -1
		if armed and suit == 0:
			facing *= -1
	player = move[0]
	boxes = move[1]
	won = boxes.all(func(i): return tile(i) == ".")
	if won:
		AudioService.play_effect("win")
		if not best(stage) or history.size() < best(stage):
			records.set_value("steps",str(stage),history.size())
			if warning.is_empty() and save_record() != OK:
				warning = "记录写入失败，本次仅临时保存"
	elif boxes != history.back()[1]:
		AudioService.play_effect("push")
	clear_action()

func undo():
	if history.is_empty():
		return
	var prev = history.pop_back()
	player = prev[0]
	boxes = prev[1]
	energy = prev[2]
	suit = prev[3]
	motion = 1.0
	won = false
	clear_action()

func help():
	var path = ""
	var route = puzzle()[1]
	for turn in history:
		if turn[4] != turn[4].to_upper() and turn[3] != season:
			path += "?"
		path += turn[4]
	if won:
		return
	if not route.begins_with(path) or route == path:
		message = "偏离参考路线，撤销或重来可跟随"
		return
	var k = route[path.length()]
	if k == k.to_lower() and suit != season:
		message = "按 Q 换上" + CLOTHES[season]
	else:
		message = ("使用能力" if k == k.to_lower() else "普通移动") + "  " + {"L":"←","R":"→","U":"↑","D":"↓"}[k.to_upper()]

func _unhandled_key_input(e):
	if not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_UP,KEY_W: step("U")
		KEY_LEFT,KEY_A: step("L")
		KEY_DOWN,KEY_S: step("D")
		KEY_RIGHT,KEY_D: step("R")
		KEY_Z: undo()
		KEY_R: restart()
		KEY_Q: change()
		KEY_SPACE: toggle()
		KEY_H: help()
		KEY_ESCAPE: leave()
		KEY_ENTER,KEY_KP_ENTER: advance()
		KEY_1,KEY_2,KEY_3,KEY_4: visit(e.keycode-KEY_1)
		KEY_BRACKETLEFT: start((stage+11)%12)
		KEY_BRACKETRIGHT: start((stage+1)%12)

func _gui_input(e):
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			drag = e.position
		elif Rect2(45,127,648,504).has_point(drag):
			var delta = e.position-drag
			if delta.length() > 15:
				if abs(delta.x)>abs(delta.y):
					step("R" if delta.x>0 else "L")
				else:
					step("D" if delta.y>0 else "U")
			drag = Vector2.ZERO

func _process(delta):
	clock += delta
	motion = minf(1,motion+delta*5.5)
	queue_redraw()

func cell(i):
	return Vector2(81+72*(i%9),163+72*floori(i/9.0))

func rect(p,w,h,tint):
	draw_rect(Rect2(p,Vector2(w,h)),Color(tint))

func ink(x,y,value,size_px,tint="fff1d1"):
	draw_string(get_theme_default_font(),Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,Color(tint))

func motif(p,t):
	match season:
		0:
			for i in 5:
				draw_circle(p+Vector2.from_angle(i*TAU/5+t)*5,4,Color("ffc6c5"))
			draw_circle(p,3,Color("ffdf87"))
		1:
			for i in 2:
				draw_arc(p+Vector2(0,6*i),9,0.3,2.84,12,Color("bdeeff"),2)
		2:
			for i in 3:
				var a = p+Vector2(i*4-4,0)
				draw_line(a+Vector2(-2,7),a+Vector2(2,-7),Color("ffd181"),2)
				draw_circle(a+Vector2(2,-6),3,Color("f4b857"))
		3:
			for i in 6:
				draw_line(p,p+Vector2.from_angle(i*TAU/6+t)*9,Color("e3edff"),2)

func panel(area, bg, border, radius=12):
	var style = StyleBoxFlat.new()
	style.bg_color = Color(bg)
	style.border_color = Color(border)
	style.set_corner_radius_all(radius)
	style.set_border_width_all(2)
	draw_style_box(style,area)

func _draw():
	var accent = TINT[season]
	var source = Rect2((season%2)*768+4,floori(season/2.0)*512+4,760,504)
	draw_texture_rect_region(SCENERY,Rect2(0,0,1152,720),source)
	rect(Vector2.ZERO,1152,720,"20161277")
	panel(Rect2(27,24,681,670),"2d241df7","bd9360",18)
	panel(Rect2(36,33,663,652),"332a21","715739",13)
	panel(Rect2(716-2,19,400,674),"29231cee","bc9158",15)
	ink(56,78,PLACES[season],31,accent)
	ink(56,110,"四 季 行 囊    /    第 %02d 站" % (stage+1),17)
	ink(371,90,NOTES[stage][0],23)
	motif(Vector2(655,78),clock*0.15)
	for i in 63:
		var p = cell(i)
		var space = Rect2(p-Vector2(37,37),Vector2(74,74))
		if tile(i) == "#":
			draw_texture_rect(WALL,space,false,Color(accent).lerp(Color.WHITE,0.63))
			if (i*17+stage)%11 < 2:
				motif(p,0.08*sin(clock))
		else:
			draw_texture_rect(PLANK,space,false,Color(1.36,1.32,1.27))
			if tile(i) == ".":
				draw_circle(p,26,Color("5a3622"))
				draw_circle(p,23,Color("ffcd67"))
				draw_circle(p,16,Color("805630"))
				draw_arc(p,28,0,TAU,48,Color("ffe4a8"),1.8,true)
	var preview_face = facing
	var markers = []
	if armed:
		for d in DIR.values():
			var target = plan(d)
			if not target.is_empty():
				draw_dashed_line(cell(player),cell(target[0]),Color.WHITE,4,7)
				markers.append(target[0])
				if abs(d) == 1:
					preview_face = -d if suit == 0 else d
	var ease = 1-pow(1-motion,2)
	var walking = motion < 1 and not history.is_empty()
	for i in boxes.size():
		var p = cell(boxes[i])
		if walking:
			p = cell(history.back()[1][i]).lerp(p,ease)
		if tile(boxes[i]) == ".":
			draw_circle(p,34,Color("fff2af"))
		draw_texture_rect(CRATE,Rect2(p-Vector2(36,36),Vector2(72,72)),false)
		if tile(boxes[i]) == ".":
			draw_circle(p,13,Color("284b3c"))
			motif(p,0)
	for index in markers:
		draw_circle(cell(index),10,Color("3e3225"))
		draw_circle(cell(index),7,Color.WHITE)
	var pos = cell(player)
	var stride = 0.0
	if walking:
		var last = history.back()
		pos = cell(last[0]).lerp(pos,ease)
		stride = sin(motion*PI)
		if abs(last[0]-player) in [2,18]:
			pos.y -= 27*stride
	var pushing = walking and boxes != history.back()[1]
	actor.paint(self,pos-Vector2(0,7),83.0,suit,clock,preview_face,stride,armed or pushing,won and not walking)
	draw_score()
	# The travel picture uses the current location even in a borrowed outfit.
	panel(Rect2(723,127,386,250),"473222","eccc93",4)
	draw_texture_rect_region(SCENERY,Rect2(726,130,380,244),source)
	actor.paint(self,Vector2(916,254),226.0,suit,clock,preview_face,0,armed or pushing,won and not walking)
	ink(729,414,CLOTHES[suit],23,TINT[suit])
	ink(729,450,ACTIONS[suit],18)
	ink(727,590,"送达  ·  "+NOTES[stage][1] if won else ("选方向施展，白点为人物落脚处" if armed else "方向键 / WASD 移动，箱子推入金环"),17,accent)
	draw_footer()

func draw_footer():
	ink(727,618,warning if warning else (message if message else "1–4 选季节    [  ] 切关    Esc 返回"),17)

func draw_score():
	for i in 12:
		var center = Vector2(384+i*23+floori(i/3.0)*8,667)
		draw_circle(center,6,Color(TINT[floori(i/3.0)]),best(i)>0, -1 if best(i)>0 else 1.5)
		if i == stage:
			draw_circle(center,10,Color.WHITE,false,1.5)
	ink(55,675,"步数  %d     最佳  %s     参考  %d" % [history.size(),str(best(stage)) if best(stage) else "—",puzzle()[1].length()],20)
