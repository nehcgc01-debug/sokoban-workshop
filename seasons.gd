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
const FLOOR = ["94bda1","8bbdc7","d2ac7f","a9b6d2"]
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
	var status = records.load(SAVE)
	if status != OK and status != ERR_FILE_NOT_FOUND:
		warning = "记录读取失败，本次仅临时保存"
	while stage < 11 and best(stage):
		stage += 1
	for i in 4:
		button(["春","夏","秋","冬"][i], 716+i*98, 54, 90, visit.bind(i))
	for i in 3:
		button("",716+i*131,112,122,choose.bind(i))
	button("换装 Q",967,203,131,change)
	button("",716,338,382,toggle)
	button("提示 H",716,475,118,help)
	button("撤销 Z",848,475,118,undo)
	button("重来 R",980,475,118,restart)
	button("返回工坊",716,606,164,leave)
	button("下一站",890,606,208,advance)
	start(stage)

func button(title,x,y,w,action):
	var b = Button.new()
	b.text = title
	b.position = Vector2(x,y)
	b.size = Vector2(w,50)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	add_child(b)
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

func restart():
	player = PUZZLES[stage][0].find("@")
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
	return PUZZLES[stage][0][i]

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
	player = move[0]
	boxes = move[1]
	won = boxes.all(func(i): return tile(i) == ".")
	if won:
		AudioService.play_effect("win")
		if not best(stage) or history.size() < best(stage):
			records.set_value("steps",str(stage),history.size())
			if warning.is_empty() and records.save(SAVE) != OK:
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
	var route = PUZZLES[stage][1]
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

func _draw():
	var accent = TINT[season]
	rect(Vector2.ZERO,1152,720,SKY[season])
	for i in 32:
		var a = clock*(0.4+i%4*0.12)+i
		var p = Vector2(fposmod(137*i+16*sin(a),1152),fposmod(i*213+clock*(9+i%7),720))
		if p.x < 32 or p.y > 695 or p.x > 1118:
			motif(p,a)
	ink(46,78,PLACES[season],36,accent)
	ink(358,78,NOTES[stage][0],24)
	for i in 63:
		var p = cell(i)
		if tile(i) == "#":
			rect(p-Vector2(35,33),70,68,"172a37")
			rect(p-Vector2(35,36),70,61,Color(SKY[season]).lightened(0.18))
			rect(p-Vector2(35,36),70,7,accent)
			if (i*17+stage)%11 < 2:
				motif(p,0.08*sin(clock))
		else:
			rect(p-Vector2(35,35),70,70,Color(FLOOR[season]).lightened(0.05*(i%2)))
			if tile(i) == ".":
				draw_circle(p,27,Color("4b4a47"))
				draw_circle(p,23,Color("ffcb68"))
				draw_circle(p,15,Color("4b4a47"))
			elif i%4 == 2:
				draw_line(p+Vector2(-25,20),p+Vector2(-12,20),Color("ffffff55"),2)
	if armed:
		for d in DIR.values():
			var target = plan(d)
			if not target.is_empty():
				draw_dashed_line(cell(player),cell(target[0]),Color.WHITE,4,7)
				draw_circle(cell(target[0]),9,Color.WHITE)
	var ease = 1-pow(1-motion,2)
	var walking = motion < 1 and not history.is_empty()
	for i in boxes.size():
		var p = cell(boxes[i])
		if walking:
			p = cell(history.back()[1][i]).lerp(p,ease)
		if tile(boxes[i]) == ".":
			draw_circle(p,34,Color("fff2af"))
		rect(p-Vector2(27,24),54,52,"643b32")
		rect(p-Vector2(27,27),54,48,"c77e4e")
		rect(p-Vector2(22,22),44,38,"985539")
		rect(p-Vector2(26,10),52,14,"eeb467")
		draw_circle(p-Vector2(0,3),14,Color(SKY[season]))
		motif(p-Vector2(0,3),0)
	var pos = cell(player)
	var stride = 0.0
	if walking:
		var last = history.back()
		pos = cell(last[0]).lerp(pos,ease)
		stride = sin(motion*PI)
		if abs(last[0]-player) in [2,18]:
			pos.y -= 27*stride
	actor.paint(self,pos,0.91,suit,clock,facing,stride,armed,won)
	landmark()
	for i in 12:
		var center = Vector2(396+i*23+floori(i/3.0)*8,669)
		draw_circle(center,6,Color(TINT[floori(i/3.0)]),best(i)>0, -1 if best(i)>0 else 1.5)
		if i == stage:
			draw_circle(center,10,Color.WHITE,false,1.5)
	ink(46,677,"步数  %d     最佳  %s     参考  %d" % [history.size(),str(best(stage)) if best(stage) else "—",PUZZLES[stage][1].length()],20)
	draw_line(Vector2(720+season*98,107),Vector2(802+season*98,107),Color(accent),3)
	ink(717,37,"四 季 行 囊    /    选择旅程",17,accent)
	rect(Vector2(716,177),382,146,"14252e")
	actor.paint(self,Vector2(770,253),1.55,suit,clock,1,0,armed,won)
	ink(823,238,CLOTHES[suit],23,TINT[suit])
	ink(825,289,ACTIONS[suit],18)
	ink(718,425,"送达  ·  "+NOTES[stage][1] if won else ("选方向施展，白点为人物落脚处" if armed else "方向键 / WASD 移动，箱子推入金环"),17,accent)
	ink(718,564,warning if warning else (message if message else "1–4 选季节    [  ] 切关    Esc 返回"),19)

func triangle(a,b,c,tint):
	draw_colored_polygon(PackedVector2Array([a,b,c]),Color(tint))

func landmark():
	# A small moving vignette on the upper edge of each board.
	draw_set_transform(Vector2(615,126),0,Vector2.ONE)
	var light = Color(TINT[season])
	draw_circle(Vector2(38,-60),18,Color("ffe7a9"))
	match season:
		0:
			for i in 3:
				var p = Vector2(-48+i*38,0)
				rect(p+Vector2(-4,-52),8,52,"9c6349")
				for j in 3:
					var q = p+Vector2((j-1)*12+2*sin(clock+i),-42-14*(j%2))
					draw_circle(q,17,Color("638e61"))
					motif(q,0)
		1:
			var top = Vector2(-6,-77+sin(clock)*3)
			draw_line(top,Vector2(-6,-19),Color("f6d898"),3)
			triangle(top+Vector2(-4,6),Vector2(-10,-26),Vector2(-46,-26),"fff1cf")
			triangle(top+Vector2(4,12),Vector2(-2,-26),Vector2(30,-26),"ec9167")
			triangle(Vector2(-52,-20),Vector2(42,-20),Vector2(0,6),"af6646")
			for i in 7:
				motif(Vector2(-58+i*19,-11+2*sin(clock*2+i)),0)
		2:
			rect(Vector2(-29,-44),48,44,"e2a963")
			triangle(Vector2(-39,-44),Vector2(-5,-68),Vector2(29,-44),"bd5d3d")
			rect(Vector2(-11,-19),12,19,"713f38")
			var hub = Vector2(-5,-47)
			for j in 4:
				var d = Vector2.from_angle(clock*0.5+j*PI/2)
				draw_line(hub,hub+d*36,Color("fff1cf"),3)
				draw_line(hub+d*16,hub+d*39,Color("fff1cf"),9)
			draw_circle(hub,6,Color("744136"))
		3:
			for i in 3:
				var p = Vector2(-52+45*i,0)
				for j in 3:
					var q = p-Vector2(0,13*j)
					triangle(q-Vector2(21,0),q-Vector2(0,38),q+Vector2(21,0),"44736d")
					triangle(q-Vector2(14,16),q-Vector2(0,39),q+Vector2(14,-16),"e9efff")
			rect(Vector2(-38,-30),58,30,"985c49")
			rect(Vector2(-22,-20),13,14,"ffda83")
			triangle(Vector2(-48,-30),Vector2(-9,-54),Vector2(30,-30),"e8edff")
	draw_line(Vector2(-73,-1),Vector2(72,-1),light,2)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
