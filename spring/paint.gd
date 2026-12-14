extends RefCounted

const Pages = preload("res://spring/pages.gd")
const VALLEY = preload("res://spring/valley.png")
const GARDEN = preload("res://spring/garden.png")
const ACCENT = ["516982","406758","875426","994c44"]
const PALE = ["d8e4ef","dcead7","f4e1bb","f9d9c8"]
const INK = "513b34"
const PAPER = "fff8ebf5"
const EDGE = "c6a680"
const TILE = 90
const X = 45
const Y = 141
var frames = {}

func box(fill,edge,radius,width=1):
	var id = str([fill,edge,radius,width])
	if not frames.has(id):
		var style = StyleBoxFlat.new()
		style.bg_color = Color(fill)
		style.border_color = Color(edge)
		style.set_corner_radius_all(radius)
		style.set_border_width_all(width)
		style.set_content_margin_all(2)
		frames[id] = style
	return frames[id]

func style(b,place,active):
	var color = ACCENT[place]
	b.add_theme_stylebox_override("normal",box(color if active else "fff9edf9",color if active else "b99a79",12))
	b.add_theme_color_override("font_color", Color("fffaf2" if active else INK))
	for key in ["hover","pressed","disabled"]:
		var bg = {"hover":"775449","pressed":"47302d","disabled":"efdfcedf"}[key]
		b.add_theme_stylebox_override(key,box(bg,"b99a79",12))
		b.add_theme_color_override("font_"+key+"_color",Color("796352" if key=="disabled" else "ffffff"))

	b.size = Vector2(b.get_meta("width"),41)

func label(v,x,y,text,size=18,color=INK):
	v.draw_string(v.get_theme_default_font(),Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(color))

func paper(v,r,fill=PAPER):
	v.draw_style_box(box("543e333c","00000000",20,0),Rect2(r.position+Vector2(1,5),r.size))
	v.draw_style_box(box(fill,EDGE,20),r)
	v.draw_style_box(box("00000000","d6ba944f",15),r.grow(-6))

func cell(i):
	return Vector2(X+45+(i%9-1)*TILE, Y+45+(floori(i/9.0)-1)*TILE)

func sprig(v,col,row,p,w):
	var uv = Rect2(2+col*313, [3,313,631,935][row],309,[302,315,296,313][row])
	v.draw_texture_rect_region(GARDEN,Rect2(p-Vector2.ONE*w/2,Vector2.ONE*w),uv)

func backdrop(v,n):
	v.draw_texture_rect_region(VALLEY,Rect2(0,0,1152,720),Rect2(4+n%2*768,16+n/2*512,760,480))
	v.draw_rect(Rect2(0,0,1152,720),Color(1.0,0.8,0.47,0.004*v.count_pages()))
	for k in 46:
		var p = Vector2(fposmod(k*173.0+17*sin(v.time*0.7+k),1152), fposmod(k*93.0+v.time*[24,132,17,-16][n],720))
		if n == 1:
			v.draw_line(p,p+Vector2(-1,9),Color("ffffff88"),1.25,true)
		else:
			v.draw_circle(p,1.5+k%3,Color("ffffff9a" if n==0 else "fff8b5cb"),true,-1,true)
			if n==3:
				v.draw_circle(p,8,Color("fff5a432"),true,-1,true)

# Rounded ink strokes for the roller ends, stencils and brass trim.
func stroke(v,a,b,ink,width):
	v.draw_line(a,b,ink,width,true)
	for end in [a,b]:
		v.draw_circle(end,width/2.0,ink,true,-1,true)

func draw_chute(v,p,entrance):
	var cream = Color("ffedbacc")
	var honey = Color("f4c77fc9")
	var umber = Color("935934")
	var rust = Color("bf4535ed")
	# Shared rails span both cells. Leave the centre line free for the preview.
	v.draw_rect(Rect2(p-Vector2(45,41),Vector2(90,82)),Color("a86e48"))
	for x in range(-36,45,18):
		var a = p+Vector2(x,-30)
		var b = p+Vector2(x,30)
		stroke(v,a,b,honey,13)
		stroke(v,a+Vector2(-2,1),b+Vector2(-2,-1),cream,3)
	for side in [-1,1]:
		var edge = p+Vector2(0,side*37)
		v.draw_rect(Rect2(edge-Vector2(45,4),Vector2(90,8)),Color("935631ab"))
		v.draw_line(edge-Vector2(45,2),edge+Vector2(45,-2),honey,2,true)
		for x in [-34,34]:
			v.draw_circle(edge+Vector2(x,0),2,cream,true,-1,true)
	# A translucent band carries the cargo marks above the flight path.
	var c = p-Vector2(0,15)
	stroke(v,c-Vector2(25,0),c+Vector2(25,0),Color("a45d37c9"),24)
	for side in [-1,1]:
		var tip = c+Vector2(side*29,0)
		for dy in [-5,5]:
			stroke(v,tip,tip+Vector2(-side*6,dy),cream,3)
	if entrance:
		# Tiny wooden parcel with a tied ribbon.
		v.draw_style_box(box("e8a556", "8e512e", 3, 1),Rect2(c-Vector2(11,8),Vector2(22,17)))
		stroke(v,c+Vector2(-9,6),c+Vector2(9,-5),honey,2)
		stroke(v,c+Vector2(-11,-5),c+Vector2(11,-5),cream,3)
		stroke(v,c-Vector2(0,7),c+Vector2(0,7),rust,2)
		for side in [-1,1]:
			v.draw_circle(c+Vector2(side*3,-8),3,rust,false,1.8,true)
	else:
		# Show the walker through the slash without a white sign background.
		v.draw_circle(c,10,Color("ffdc91cc"),true,-1,true)
		v.draw_circle(c-Vector2(0,5),2,umber,true,-1,true)
		stroke(v,c-Vector2(0,2),c+Vector2(0,2),umber,2)
		for side in [-1,1]:
			stroke(v,c-Vector2(0,2),c+Vector2(side*4,0),umber,1.6)
			stroke(v,c+Vector2(0,2),c+Vector2(side*3,6),umber,1.8)
		v.draw_circle(c,10,rust,false,2.4,true)
		stroke(v,c-Vector2(7,7),c+Vector2(7,7),rust,2.5)

func board(v):
	var n = v.place
	var s = v.state
	var color = ACCENT[n]
	paper(v,Rect2(24,22,672,581),"fff8eaf2")
	label(v,53,59,"春 日 笺    /    "+Pages.PLACES[n]+"    ·    "+v.NAMES[v.page/6]+"    %02d / 06"%(v.page%6+1),18,color)
	label(v,51,107,Pages.LETTERS[v.page][0],32)
	label(v,462,104,"步数  %d     最佳  %s"%[v.history.size(),str(v.best(v.page)) if v.best(v.page) else "—"],18)
	sprig(v,n,3,Vector2(629,62),66)
	v.draw_line(Vector2(49,125),Vector2(670,125),Color("caa477"),1.0,true)
	var r = Rect2(X,Y,TILE*7,TILE*5)
	v.draw_style_box(box("bd956b","ab8158",10),r.grow(4))
	for line in range(1,6):
		for col in range(1,8):
			var i = line*9+col
			var p = cell(i)
			var area = Rect2(p-Vector2.ONE*45,Vector2.ONE*90)
			var tile = v.garden.board[i]
			var shade = Color(PALE[n]).lerp(Color("fffaef"),0.48 if (line+col)%2==0 else 0.77)
			v.draw_rect(area,shade)
			v.draw_rect(area,Color("9166434c"),false,1)
			if tile == "#":
				v.draw_rect(area,Color("563f302d"))
				sprig(v,n,0,p-Vector2(0,3),94)
			elif tile == "=":
				draw_chute(v,p,v.garden.board[i-1] != "=")
			elif tile == ".":
				sprig(v,n,2,p,81)
				v.draw_circle(p,14,Color("e5a23c"))
				v.draw_circle(p,9,Color("fff1aa"))
	var moving = v.motion<1 and not v.history.is_empty()
	var old = v.history.back()[0] if moving else s
	var blend = smoothstep(0,1,v.motion)
	for slot in [2,3]:
		if s[slot]<0:
			continue
		var start = cell(old[slot])
		var finish = cell(s[slot])
		var p = start.lerp(finish,blend)
		if moving and start != finish and v.actor.mode == v.actor.PUSH:
			# Keep the first tile in contact with the hands. Only the
			# remaining distance glides independently after release.
			var first = start.move_toward(finish,TILE)
			p = start.lerp(first,smoothstep(0.13,1.0,v.motion))
			p += (finish-first)*smoothstep(0.38,1.0,v.motion)
		var lit = s[slot] in v.garden.goals and not moving
		if lit:
			v.draw_circle(p,43,Color("ffdc77"))
			if v.won and v.sparkle < 1:
				var glow = Color("f4a63c")
				glow.a = 1.0-v.sparkle
				for k in 9:
					var offset = Vector2.from_angle(TAU*k/9.0)*(35+34*v.sparkle)
					var center = p+offset-Vector2(0,15*v.sparkle)
					v.draw_line(center-Vector2(4,0),center+Vector2(4,0),glow,2,true)
					v.draw_line(center-Vector2(0,6),center+Vector2(0,6),glow,2,true)
		sprig(v,n,1,p,72)
		if lit:
			v.draw_circle(p+Vector2(28,26),14,Color("496851"))
			label(v,p.x+19,p.y+33,"✓",20,"ffffff")
	if not moving and not v.won:
		var pulling = v.wants_pull(Input.is_key_pressed(KEY_SHIFT))
		for key in v.ARROWS:
			var next = v.garden.move(s,v.who,key.to_lower() if pulling else key)
			for slot in [2,3]:
				if s[slot]!=next[slot]:
					var p = cell(next[slot])
					v.draw_dashed_line(cell(s[slot]),p,Color(color),3,7)
					v.draw_arc(p,12,0,TAU,32,Color(color),3,true)
	for id in [1-v.who,v.who]:
		if s[id]<0:
			continue
		var p = cell(old[id]).lerp(cell(s[id]),blend)
		var selected = id==v.who and not v.won
		if selected:
			v.draw_circle(p,40,Color("ffc2696b"))
			v.draw_arc(p,39,0,TAU,48,Color(color),2,true)
		v.actor.show_pose(v,id,p-Vector2(0,4),86,n)
		if selected:
			var t = p-Vector2(0,46+2*sin(v.time*3))
			v.draw_colored_polygon(PackedVector2Array([t,t+Vector2(-8,-10),t+Vector2(8,-10)]),Color(color))

func mailbox(v):
	var page = v.sent[v.letter_index]
	var n = Pages.place_for(page)
	var color = ACCENT[n]
	backdrop(v,n)
	paper(v,Rect2(30,35,636,644))
	var letter = Pages.LETTERS[page]
	label(v,77,99,"春 日 笺   /   "+Pages.PLACES[n]+"   /   "+v.NAMES[page/6]+"的信",20,color)
	label(v,74,173,letter[0],36)
	sprig(v,n,3,Vector2(566,129),130)
	for i in 4:
		var y = 257+i*60
		var line = letter[1+i/2].split("\n")[i%2]
		label(v,80,y,line,24)
		v.draw_line(Vector2(79,y+16),Vector2(606,y+16),Color("d2b993"),1)
	label(v,83,546,"已寄出的信    %02d  /  %02d"%[v.letter_index+1,v.sent.size()],18,color)
	if page >= 12:
		v.actor.show_pose(v,0,Vector2(782,435),310,n)
		v.actor.show_pose(v,1,Vector2(1016,435),310,n)
	else:
		v.actor.show_pose(v,page/6,Vector2(904,391),480,n)

func paint(v):
	v.actor.hide_all()
	if v.letter_index >= 0:
		mailbox(v)
		return
	var n = v.place
	backdrop(v,n)
	var color = ACCENT[n]
	var duo = v.page >= 12
	if not v.ending:
		board(v)
		for id in 2:
			if v.state[id] == -1:
				continue
			var x = 820+id*193 if duo else 924
			v.actor.show_pose(v,id,Vector2(x,269 if duo else 265),252 if duo else 278,n)
		paper(v,Rect2(723,408,395,282))
		var line = Pages.LETTERS[v.page][2 if v.won else 1].split("\n")
		label(v,750,446,v.NAMES[v.who]+"   /   "+Pages.COATS[v.who][n],18,color)
		label(v,995,446,"已寄 %02d/18"%v.count_pages(),16,color)
		v.draw_line(Vector2(748,459),Vector2(1092,459),Color("d6b788"))
		for i in 2:
			label(v,749,491+i*31,line[i],19)
		if v.won:
			label(v,749,575,"花环都亮了，这封信已寄出。",18,color)
		elif not duo:
			label(v,749,565,"小禾能近推，按 Shift + 方向键回拉。" if v.who==0 else "阿榆把箱子推出去，碰到阻挡才停。",18,color)
			label(v,749,596,"把每个蝴蝶结箱子放入花环。",17)
		else:
			label(v,750,611,"小禾 Shift + 方向键回拉    ·    阿榆远推",16,color)
		v.draw_style_box(box(PAPER,EDGE,12),Rect2(30,659,663,39))
		var tip = "方向键、WASD 或滑动    ·    把箱子送进花环"
		if v.page==0 and v.history.is_empty():
			tip = "按住 Shift，再按 →，把身后的箱子拉过来。"
		elif v.page==6 and v.history.is_empty():
			tip = "向右推箱。花环不会让箱子停下，试着借墙挡住它。"
		elif v.page == 12 and v.history.is_empty():
			tip = "木槽只运箱子，人不能走。按 Q 换人，配合送入花环。"
		elif duo:
			tip = "木槽只运箱子。按 Q 换人，配合送入花环。"
		if v.won:
			tip = "信笺已收好。按回车继续，按 B 翻阅信匣。"
		if v.message:
			tip = v.message
		if not v.save_ok:
			tip = "进度读写失败，本次仅临时保存。  "+v.message
		label(v,46,685,tip,17,color)
	else:
		v.actor.show_pose(v,0,Vector2(231,407),478,n)
		v.actor.show_pose(v,1,Vector2(521,407),478,n)
		paper(v,Rect2(724,151,393,539))
		sprig(v,3,3,Vector2(922,228),115)
		label(v,770,336,"春日笺  ·  尾声",32,color)
		for i in 6:
			label(v,765,387+33*i,[
				"第二年，第一场雪落下的时候，",
				"山屋门口摆着两双沾雪的靴子。",
				"小禾在窗台种下了雪滴花。",
				"阿榆把圆窗里的灯调暗了一点。",
				"“这回，花也能睡个好觉了。”",
				"她们把第十八封信收进抽屉。"][i],18)
