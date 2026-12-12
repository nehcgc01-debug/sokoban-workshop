extends RefCounted

# Coordinates are local to the puppet, with the boots at y=30.
var canvas: Control
const CLOTH = ["579762","f7efcf","436185","a54950"]
const EDGE = "303144"

func dot(x,y,r,tint):
	canvas.draw_circle(Vector2(x,y),r,Color(tint))

func stroke(x,y,u,v,w,tint):
	canvas.draw_line(Vector2(x,y),Vector2(u,v),Color(tint),w,true)

func shape(points,tint):
	canvas.draw_colored_polygon(PackedVector2Array(points),Color(tint))

func paint(view,at,scale,suit,t,face,stride,ready,happy):
	canvas = view
	var bob = sin(t*2.8)*0.8 - abs(stride)*2
	var wave = sin(t*4.0)
	canvas.draw_set_transform(at,0,Vector2(face,1)*scale)
	for side in [-1,1]:
		var leg = side*stride
		stroke(7*side,17,7*side+leg*4,26-abs(leg)*2,7,EDGE)
		dot(7*side+leg*4,26-abs(leg)*2,5,"754538")
	canvas.draw_set_transform(at+Vector2(0,bob)*scale,0,Vector2(face,1)*scale)
	if suit == 3:
		stroke(-9,6,-26,8+wave*4,6,"edb05d")
		stroke(-26,8+wave*4,-30,6+wave*4,5,"ffc986")
	for side in [-1,1]:
		var y = 15+side*stride*4
		if happy and side==1:
			y = -4+wave*3
		elif ready:
			y = 7
		stroke(10*side,7,19*side,y,8,CLOTH[suit])
		dot(19*side,y,4,"ffcea3")
	shape([Vector2(-11,3),Vector2(11,3),Vector2(15,22),Vector2(-15,22)],CLOTH[suit])
	match suit:
		0:
			for side in [-1,1]:
				stroke(side*9,4,side*6,14,3,"e9e1a8")
			stroke(-7,17,7,17,7,"efc275")
			stroke(2,15,7,10,3,"244e47")
		1:
			for side in [-1,1]:
				stroke(side*11,6,0,14,4,"29507b")
			dot(0,14,3,"dc6247")
			stroke(-13,20,13,20,2,"29507b")
		2:
			for side in [-1,1]:
				stroke(side*10,5,side*6,14,4,"b17044")
				dot(side*6,13,2,"ffcc6d")
			stroke(-6,17,6,17,5,"273e5a")
		3:
			stroke(-14,7,14,7,7,"ffca79")
			stroke(-14,20,14,20,4,"ffe8c5")
			dot(0,14,2,"ffda84")
	dot(0,-11,21,EDGE)
	dot(0,-12,20,"329da7")
	dot(1,-8,16,"ffe1bb")
	for side in [-1,1]:
		dot(side*17,-6,5,"287d9a")
		dot(side*10,-4,2.6,"f5aa8a")
		var x = side*7+1
		if happy or fmod(t,3.9)<0.14:
			stroke(x-2,-8,x+2,-8,2,EDGE)
		else:
			dot(x,-8,2.5,EDGE)
			dot(x+0.6,-9,0.85,"ffffff")
	stroke(-1,-2,2,-1,1.4,EDGE)
	stroke(2,-1,4,-2.5,1.4,EDGE)
	dot(-6,-21,10,"4dc4be")
	dot(7,-21,9,"40b9b5")
	stroke(-12,-24,-5,-27,2,"94e5d3")
	if suit == 3:
		dot(0,-23,14,"a54950")
		stroke(-17,-21,17,-21,6,"ffe4be")
		dot(0,-37,5,"ffe4be")
	elif suit == 1:
		stroke(-11,-28,12,-28,6,"fff8dd")
		stroke(-9,-32,10,-32,4,"34557d")
	elif suit == 0:
		stroke(-23,-24,23,-24,5,"ffcf75")
		stroke(-13,-29,13,-29,7,"e7ac53")
	else:
		stroke(-14,-25,12,-30,8,"be6d39")
		stroke(4,-26,21,-26,4,"eb954c")
	for i in 5:
		dot(-15+cos(i*TAU/5)*4,-17+sin(i*TAU/5)*4,3.2,"f58041")
	dot(-15,-17,2.6,"ffdf78")
	canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
