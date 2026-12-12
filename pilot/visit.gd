extends "res://seasons.gd"

# Two-stop research scene. Nothing is read from or written to campaign progress.
const FALL = 8
const SNOW = 9
const MAPS = [
	["#########" +
	 "###   ###" +
	 "#      .#" +
	 "# $ . # #" +
	 "# $##   #" +
	 "##@#    #" +
	 "#########", "uLURRLLURRRRR"],
	["#########" +
	 "###   ###" +
	 "# $    .#" +
	 "#  #  ###" +
	 "#@ ##  ##" +
	 "#   #####" +
	 "#########", "UUr"]
]
var has_coat = false
var first_tick = 0
var events = []
var ended = false
var loading_stage = false

func initial_stage():
	stage = FALL
	first_tick = Time.get_ticks_msec()

func puzzle():
	return MAPS[stage-FALL]

func save_record():
	return OK

func note(event):
	events.append([Time.get_ticks_msec()-first_tick,stage+1,event,suit,energy,history.size()])

func start(index):
	if ended or index not in [FALL,SNOW] or (index == SNOW and not best(FALL)):
		return
	if index == SNOW:
		has_coat = true
	loading_stage = true
	super.start(index)
	loading_stage = false
	note("enter")

func refresh():
	super.refresh()
	for i in 7:
		controls[i].visible = i in [2,3]
	for i in [2,3]:
		var b = controls[i]
		b.position = Vector2(725+(i-2)*195,53)
		b.size = Vector2(187,49)
		b.text = "秋 · 雪前的行李" if i == 2 else "冬 · 松林里的脚印"
		b.disabled = season == i or (i == 3 and not best(FALL))
		b.add_theme_color_override("font_disabled_color",Color(TINT[i]) if i == season else Color("a09785"))
	controls[7].disabled = not has_coat or won
	controls[9].visible = false
	controls[10].position.x = 725
	controls[10].size.x = 187
	controls[11].position.x = 920
	controls[11].size.x = 187
	controls[12].text = "结束试玩"
	controls[13].visible = won and stage == FALL

func change():
	if has_coat and not won:
		suit = 5-suit
		clear_action()
		note("outfit")

func step(key):
	if won or ended:
		return
	var before = history.size()
	var old_boxes = boxes.duplicate()
	var slide = armed and suit == 3
	super.step(key)
	if before == history.size():
		if slide:
			note("blocked")
		return
	if slide:
		var distance = 0
		for i in boxes.size():
			distance = maxi(distance,roundi(cell(boxes[i]).distance_to(cell(old_boxes[i]))/72.0))
		note("slide_%d" % distance)
	if won:
		note("clear")

func restart():
	super.restart()
	if not loading_stage:
		note("reset")

func undo():
	if history.size():
		super.undo()
		note("undo")

func advance():
	if won and stage == FALL:
		start(SNOW)

func leave():
	if ended:
		return
	ended = true
	note("end")
	# The facilitator copies the event list from Godot Output after the session.
	print("PILOT_V1 ",JSON.stringify(events))
	GameState.request_quit()

func _unhandled_key_input(e):
	if ended or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_1,KEY_2,KEY_BRACKETLEFT,KEY_BRACKETRIGHT:
			var target = FALL if e.keycode in [KEY_1,KEY_BRACKETLEFT] else SNOW
			if stage != target:
				start(target)
		KEY_3,KEY_4,KEY_H:
			return
		_:
			super._unhandled_key_input(e)

func draw_score():
	ink(55,675,"步数  %d     本次最佳  %s" % [history.size(),str(best(stage)) if best(stage) else "—"],20)

func draw_footer():
	var keys = "空格后按方向键发动能力   ·   Z 撤销"
	if has_coat:
		keys = "1 / 2 选站    Q 换装    空格 + 方向键"
	ink(727,618,message if message else keys,17)
