extends Control

const MAPS = [
	"##########       ##@  #   ## $  .  ## #   # ##       ##########",
	"##########       ###      ###    $ ##   #  .##      @##########",
	"##########    # ####      ##. # $  ## $ @   ##    .  ##########",
	"##########   # # ##       ## $$#   ##   # @ ## .    .##########",
	"########## ##  # ###     .##   @   ## $  $  ##    .# ##########",
	"########## #   # ##   $ # ##  #    ##   #  @## .  $. ##########",
	"###########    ..##   $## ## @.    ### #$$  ##      ###########",
	"########## #    .### $$# ###    .@ ##    .$###   #   ##########",
]
const ROUTES = ['DR', 'LLUURURD', 'UURDLDLLDLU', 'LUULLDDLDRUUULD', 'RRDLLDLUULDLDRUUUR', 'LDLLLULUURRURDLLLDDRDRR', 'DDRRUDLLUURRDDRURRULLLULUR', 'UULLDDRDDRULULLLURURRRLLDLDRLDR']
const LETTERS = [
	["面包房的酵母", "第一炉刚出锅。\n给你留了个耳朵最脆的。"],
	["钟楼的发条", "钟又走了。我把它拨慢一分，\n让赶末班车的人喘口气。"],
	["车站的两盏灯", "月台亮了。雪地里多出一串\n小脚印，原来是猫来接我。"],
	["裁缝铺的绒线", "剩下的线织了条小围巾。\n那只猫肯让我量脖子了。"],
	["河岸的旧琴键", "今晚弹错了三个音。\n窗外的小听众还是喵了一声。"],
	["照相馆的相纸", "照片洗好了。快门响时，\n大家都在看猫，只有猫看镜头。"],
	["长桌旁的碗筷", "数来数去，多了一副。\n别收走，送信的人还没到。"],
	["寄往工坊的信", "最后这封，写给你。\n汤还热着，门没锁。回家吧。"]
]
const FILE = "user://snow_mail.cfg"
const PLAYER = preload("res://art/player.png")
const DIR = {"U":-9,"D":9,"L":-1,"R":1}
var records = ConfigFile.new()
var stage = 0
var player = 0
var boxes = []
var history = []
var won = false
var warning = ""
var hint = ""
var slide = -1
var origin = -1
var time = 0.0
var clock = 0.0
var buttons = []
var drag_start = Vector2.ZERO

func _ready():
	var err = records.load(FILE)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		warning = "记录读取失败，本次仅临时保存"
	while stage < 7 and best() > 0:
		stage += 1
	for i in 8:
		add_button(str(i+1), Vector2(728+i*48, 146), Vector2(44,46), start.bind(i))
	add_button("提示 H", Vector2(728,470), Vector2(116,52), help)
	add_button("撤销 Z", Vector2(856,470), Vector2(116,52), undo)
	add_button("重来 R", Vector2(984,470), Vector2(120,52), restart)
	add_button("返回工坊", Vector2(728,610), Vector2(158,54), leave)
	add_button("下一封", Vector2(900,610), Vector2(204,54), advance)
	start(stage)

func add_button(title, pos, extent, action):
	var b = Button.new()
	b.text = title
	b.position = pos
	b.focus_mode = Control.FOCUS_NONE
	if extent.x < 50:
		for state in ["normal","hover","pressed","disabled"]:
			var style = b.get_theme_stylebox(state).duplicate()
			style.content_margin_left = 4
			style.content_margin_right = 4
			style.content_margin_top = 4
			style.content_margin_bottom = 4
			b.add_theme_stylebox_override(state,style)
		b.add_theme_color_override("font_disabled_color",Color("fff1ba"))
	b.pressed.connect(action)
	add_child(b)
	buttons.append(b)
	b.size = extent

func best():
	return int(records.get_value("moves",str(stage),0))

func restart():
	start(stage)

func start(index):
	stage = index
	player = MAPS[index].find("@")
	boxes.clear()
	for i in 63:
		if MAPS[index][i] == "$":
			boxes.append(i)
	history.clear()
	slide = -1
	won = false
	hint = ""
	refresh()

func refresh():
	for i in 8:
		buttons[i].disabled = i == stage
		buttons[i].modulate = Color("ffcc77") if records.has_section_key("moves",str(i)) else Color.WHITE
	buttons[12].visible = won
	buttons[12].text = "收工  ↵" if stage == 7 else "下一封  ↵"
	buttons[9].disabled = history.is_empty()
	buttons[8].disabled = won
	queue_redraw()

func advance():
	if won:
		if stage == 7:
			leave()
		else:
			start(stage+1)

func leave():
	get_tree().change_scene_to_file("res://main_menu.tscn")

func undo():
	if history.is_empty():
		return
	var last = history.pop_back()
	player = last[0]
	boxes = last[1]
	slide = -1
	won = false
	hint = ""
	refresh()

func help():
	var path = ""
	for turn in history:
		path += turn[2]
	var route = ROUTES[stage]
	hint = "参考路线下一步   " + {"L":"←","R":"→","U":"↑","D":"↓"}[route[path.length()]] if route.begins_with(path) and path != route else "已偏离参考路线，可撤销或重来"

func free_cell(i):
	return MAPS[stage][i] != "#" and i not in boxes

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			drag_start = event.position
		elif Rect2(45,127,648,504).has_point(drag_start):
			var delta = event.position - drag_start
			if delta.length() < 16:
				delta = event.position - cell(player)
			if delta.length() >= 16:
				if abs(delta.x) > abs(delta.y):
					step("R" if delta.x > 0 else "L")
				else:
					step("D" if delta.y > 0 else "U")
			drag_start = Vector2.ZERO

func destination(next, d):
	var end = next
	while free_cell(end+d):
		end += d
		if MAPS[stage][end] == ".":
			break
	return end

func step(key):
	if won:
		return
	var d = DIR[key]
	var next = player+d
	if MAPS[stage][next] == "#":
		return
	var end = next
	if next in boxes:
		end = destination(next,d)
		if end == next:
			return
	history.append([player,boxes.duplicate(),key])
	player = next
	hint = ""
	if end != next:
		boxes[boxes.find(next)] = end
		origin = next
		slide = end
		time = 0.0
		won = boxes.all(func(i): return MAPS[stage][i] == ".")
		AudioService.play_effect("win" if won else ("goal" if MAPS[stage][end] == "." else "push"))
		if won and (best() == 0 or history.size() < best()):
			records.set_value("moves",str(stage),history.size())
			if warning.is_empty() and records.save(FILE) != OK:
				warning = "写入失败，本次仅临时保存"
	refresh()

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
		KEY_H: help()
		KEY_ESCAPE: leave()
		KEY_ENTER,KEY_KP_ENTER: advance()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8: start(e.keycode-KEY_1)

func _process(delta):
	clock += delta
	time = minf(1.0,time+delta*6)
	queue_redraw()

func cell(i):
	return Vector2(81+72*(i%9),163+72*floori(i/9.0))

func block(p,w,h,tint):
	draw_rect(Rect2(p,Vector2(w,h)),Color(tint))

func ink(x,y,value,size_px,tint="ffebc7"):
	draw_string(get_theme_default_font(),Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,Color(tint))

func _draw():
	block(Vector2.ZERO,1152,720,"142736")
	for i in 95:
		draw_circle(Vector2(fmod(i*271+sin(clock+i)*9,1152),fmod(i*113+clock*(8+i%13),720)),1+i%2,Color("bfeafa66"))
	ink(46,81,"雪夜邮局",42)
	ink(257,78,"第 %02d 封    /    %s" % [stage+1,LETTERS[stage][0]],24,"90dbd4")
	for i in 63:
		var p = cell(i)
		if MAPS[stage][i] == "#":
			block(p-Vector2(35,33),70,70,"243648")
			block(p-Vector2(35,36),70,62,"445e70")
			block(p-Vector2(35,36),70,8,"c5e5e3")
			block(p-Vector2(24,13),24,4,"506d80")
		else:
			block(p-Vector2(35,35),70,70,"81baba" if i%2 else "8bc6c5")
			draw_line(p+Vector2(-26,2),p+Vector2(-8,-16),Color("bce5df"),3)
			if MAPS[stage][i] == ".":
				draw_circle(p,29,Color("326269"))
				draw_circle(p,24,Color("ffce73"))
				draw_circle(p,16,Color("326269"))
	# Show landing points before committing to a push.
	if not won and (slide == -1 or time >= 1.0):
		for d in DIR.values():
			var adjacent = player+d
			if adjacent in boxes:
				var target = destination(adjacent,d)
				if target != adjacent:
					draw_dashed_line(cell(adjacent),cell(target),Color("fff5d6"),4,9)
					draw_circle(cell(target),8,Color("fff5d6"))
	draw_texture_rect(PLAYER,Rect2(cell(player)-Vector2(26,36),Vector2(52,66)),false)
	for i in boxes:
		var p = cell(i)
		if i == slide:
			p = cell(origin).lerp(p,1-pow(1-time,3))
		if MAPS[stage][i] == ".":
			draw_circle(p,34,Color("fff3ad"))
		block(p-Vector2(27,23),54,52,"723e38")
		block(p-Vector2(27,27),54,48,"d97647")
		block(p-Vector2(5,27),10,56,"f9bd6d")
		block(p-Vector2(27,8),54,10,"ffdea2")
		draw_circle(p-Vector2(0,3),8,Color("aa3732"))
	ink(46,681,"步数  %d      最佳  %s      参考  %d" % [history.size(),str(best()) if best() else "—",ROUTES[stage].length()],21)
	ink(728,56,"河岸街   /   亮灯的窗",19,"96d6ca")
	for i in 8:
		var p = Vector2(732+i*48,78)
		var lit = records.has_section_key("moves",str(i))
		if lit:
			draw_circle(p+Vector2(16,21),31,Color("ffd37922"))
		block(p,32,42,"ffcb72" if lit else "496375")
		block(p+Vector2(14,0),4,42,"293b49")
		block(p+Vector2(0,16),32,4,"293b49")
		block(p+Vector2(-4,42),40,5,"c7e1e3")
	block(Vector2(728,224),376,214,"f6e7c7")
	block(Vector2(728,224),8,214,"cc6046")
	ink(754,269,"来自街坊的回信" if won else "冰面投递须知",24,"843d32")
	var lines = LETTERS[stage][1] if won else "推一下，包裹会一直滑到\n金环、墙边或另一个包裹前。\n让每个金环都收到包裹。"
	var y = 316
	for line in lines.split("\n"):
		ink(754,y,line,20,"383538")
		y += 35
	ink(754,420,warning if warning else ("已送达" if won else "方向键、WASD 或滑动"),16,"883c32")
	ink(728,570,hint if hint else "虚线预示落点   ·   1–8 选信   ·   Esc 返回",19,"9ad8d0")
