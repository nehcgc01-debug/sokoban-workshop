extends RefCounted

enum { STAND, REST, PASS, STRIDE, PUSH, TUG, CHEER }
const SHEETS = [
	preload("res://spring/travelers.png"), preload("res://spring/poses/rest.png"),
	preload("res://spring/poses/pass.png"), preload("res://spring/poses/stride.png"),
	preload("res://spring/poses/push.png"), preload("res://spring/poses/tug.png"),
	preload("res://spring/poses/cheer.png")
]
const COVERAGE = preload("res://spring/poses/coverage.gdshader")
const CUTOFFS = {STRIDE:0.927, PUSH:0.885, TUG:0.835}
# Boot line measured separately for each row. Keep feet on the ground
# through the transition from a standing to a braced pose.
const SOLES = [[504,506],[504,506],[504,506],[486,493],[497,500],[469,479],[495,502]]
var frames = {}
var sprites = []
var facing = [1,-1]
var idle = [0.0,0.0]
var mode = STAND
var direction = Vector2.RIGHT

func attach(book):
	for pose in CUTOFFS:
		var mat = ShaderMaterial.new()
		mat.shader = COVERAGE
		mat.set_shader_parameter("cutoff",CUTOFFS[pose])
		frames[pose] = mat
	for i in 4:
		var sprite = Sprite2D.new()
		sprite.region_enabled = true
		sprite.region_filter_clip_enabled = true
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		book.add_child(sprite)
		sprites.append(sprite)

func reset():
	facing = [1,-1]
	idle = [0.0,0.0]
	mode = STAND

func start(who,key,pulling,pushing):
	mode = TUG if pulling else (PUSH if pushing else STRIDE)
	direction = {"L":Vector2.LEFT,"R":Vector2.RIGHT,"U":Vector2.UP,"D":Vector2.DOWN}[key]
	if direction.x:
		facing[who] = int(direction.x) * (-1 if pulling else 1)
	idle[who] = 0.0

func pose_for(v,id):
	if v.ending or v.letter_index >= 0:
		return resting(id)
	if v.motion < 1 and id == v.who:
		if mode == STRIDE:
			return STRIDE if v.motion >= 0.24 and v.motion < 0.68 else PASS
		if mode == TUG:
			return TUG
		if v.motion < 0.14:
			return PASS
		return PUSH if v.motion < 0.86 else PASS
	if v.won and v.motion >= 1 and v.sparkle < 0.8:
		return CHEER
	return resting(id)

func resting(id):
	# The two girls pause at different times, even while the other one moves.
	var t = fmod(idle[id],5.2+id*0.93)
	if t >= 1.65+id*0.95 and t < 2.86+id*1.08:
		return REST
	if t > 4.37 and t < 4.64:
		return REST
	return STAND

func hide_all():
	for sprite in sprites:
		sprite.hide()

func show_pose(v,id,p,h,n):
	var board = h < 100
	var sprite = sprites[id if board else id+2]
	var pose = pose_for(v,id)
	var flip = facing[id] if not v.ending and v.letter_index < 0 else (1 if id == 0 else -1)
	var uv = Rect2(n*384+3,id*512+2,378,508)
	# The mechanic braces a little further left in the middle two cells.
	if pose == PUSH and id == 1:
		var edges = [3,374,749,1136,1534]
		uv.position.x = edges[n]
		uv.size.x = edges[n+1]-edges[n]-1
	var unit = h/509.0
	var lift = 0.0
	var offset = Vector2.ZERO
	if pose == CHEER:
		var jump = clampf((v.sparkle-id*0.075)/0.61,0,1)
		lift = 0.089 * 4.0*jump*(1-jump)
	elif pose in [STRIDE,PASS]:
		lift = 0.047*sin(PI*v.motion)
		if not board:
			offset = direction*h*0.018*sin(PI*v.motion)
	elif pose in [TUG,PUSH]:
		var effort = sin(PI*v.motion)
		if board:
			offset = direction * ((26.0 if direction.x else 14.0) if pose == PUSH else -12.0) * effort
		else:
			offset = direction*h*0.022*effort
	else:
		# Weight shifts between planted feet under the changing idle drawing.
		var phase = v.time*2.35+id*1.8
		offset.x = h*0.005*sin(phase)
		lift = 0.003*(1.0-cos(phase))
	var base = p+Vector2(0,h*0.49)
	if not board:
		v.draw_set_transform(base,0,Vector2(1,0.16))
		v.draw_circle(Vector2.ZERO,h*(0.20-lift*0.45),Color("49201044"),true,-1,true)
		v.draw_set_transform(Vector2.ZERO)
		for k in 6:
			v.draw_circle(p,h*(0.34+0.03*k),Color("fff8d810"),true,-1,true)
	if board and pose == TUG:
		var hand = p+Vector2(22*flip,-5)+offset
		var knot = p-direction*88+Vector2(0,-13)
		v.draw_line(hand,knot,Color("b95542"),3,true)
	sprite.position = base+offset-Vector2(0,(SOLES[pose][id]-256)*unit+h*lift)
	sprite.scale = Vector2.ONE*unit
	sprite.flip_h = flip < 0
	sprite.texture = SHEETS[pose]
	sprite.material = frames.get(pose)
	sprite.region_rect = uv
	sprite.show()
