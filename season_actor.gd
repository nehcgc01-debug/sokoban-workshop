extends RefCounted

# Source gutters differ slightly between poses. Keep the original aspect ratio.
const SHEETS = [
	preload("res://art/season_walk.png"),
	preload("res://art/season_push.png"),
	preload("res://art/season_cheer.png"),
	preload("res://art/season_blink.png")
]
const EDGES = [[24,450,879,1310,1756], [0,438,881,1325,1768], [25,450,880,1310,1750]]

func paint(view, at, height, suit, t, face, stride, ready, happy):
	var pose = 2 if happy else (1 if ready else 0)
	if pose == 0 and fmod(t+0.7,3.9) < 0.14:
		pose = 3
	var bounds = EDGES[0 if pose == 3 else pose]
	var source = Rect2(bounds[suit],48 if pose == 1 else 0,bounds[suit+1]-bounds[suit],805 if pose == 1 else 887)
	var size = source.size * (height / source.size.y)
	var lift = sin(t*2.6)*0.007 + stride*0.045
	if happy:
		lift += maxf(0,sin(t*4))*0.025
	var flip = face if pose == 1 else 1
	view.draw_set_transform(at,0,Vector2(1,0.23))
	view.draw_circle(Vector2(0,height*2.1),height*0.2,Color("21100966"))
	view.draw_set_transform(at-Vector2(0,lift*height),0,Vector2(flip,1))
	view.draw_texture_rect_region(SHEETS[pose],Rect2(-size/2,size),source)
	view.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
