extends RefCounted

const Pages = preload("res://spring/pages.gd")
const DIR = {"R":1, "L":-1, "U":-9, "D":9}
var board: String
var start: Vector4i
var goals: Array[int] = []

func _init(index: int):
	board = "".join(Pages.GARDENS[index])
	var first = board.find("$")
	start = Vector4i(board.find("@"), board.find("&"), first, board.find("$", first + 1))
	for i in board.length():
		if board[i] == ".":
			goals.append(i)

func solved(s: Vector4i) -> bool:
	return s.z in goals and (s.w < 0 or s.w in goals)

func vacant(i: int, s: Vector4i) -> bool:
	return board[i] != "#" and i != s.x and i != s.y and i != s.z and i != s.w

# Lowercase means Xiaohe pulls the box BEHIND her as she takes a step.
# The state keeps crate identity for animation. Search alone can reorder it.
func move(s: Vector4i, who: int, key: String) -> Vector4i:
	var p = s[who]
	if p < 0:
		return s
	var d: int = DIR[key.to_upper()]
	var j = p + d
	if board[j] in ["#", "="] or j == s[1-who]:
		return s
	if key == key.to_lower():
		if who != 0 or not vacant(j,s) or (p-d != s.z and p-d != s.w):
			return s
		s[2 if p-d == s.z else 3] = p
	elif j == s.z or j == s.w:
		var landing = j + d
		if not vacant(landing,s):
			return s
		if who == 1:
			while vacant(landing+d,s):
				landing += d
		s[2 if j == s.z else 3] = landing
	s[who] = j
	return s

# Switching is free. Expand one displacement by either traveler per edge.
# Fix the tie order so asking again after a suggested switch cannot loop.
class Search:
	const ACTIONS = ["R","L","U","D","r","l","u","d"]
	var queue = []
	var seen = {}
	var cursor = 0
	var garden
	var answer = []
	var done = false
	var can_pull = true
	var can_slide = true

	func _init(model, s: Vector4i):
		garden = model
		enqueue(s, [], 0)

	func enqueue(s: Vector4i, first: Array, steps: int):
		if s.w >= 0 and s.z > s.w:
			s = Vector4i(s.x, s.y, s.w, s.z)
		if not seen.has(s):
			seen[s] = true
			queue.append([s, first, steps])

	func run(budget: int):
		var until = Time.get_ticks_usec() + budget
		while cursor < queue.size() and not done:
			var row = queue[cursor]
			cursor += 1
			var s: Vector4i = row[0]
			for who in 2:
				if s[who] < 0:
					continue
				for k in (8 if who == 0 and can_pull else 4):
					var key = ACTIONS[k]
					var after: Vector4i = garden.move(s,who,key)
					if after == s:
						continue
					if not can_slide and who == 1 and (after.z != s.z or after.w != s.w):
						continue
					var first = [who,key] if row[1].is_empty() else row[1]
					if garden.solved(after):
						answer = [first[0],first[1],row[2]+1]
						done = true
						return
					enqueue(after,first,row[2]+1)
			if Time.get_ticks_usec() >= until:
				break
		done = done or cursor == queue.size()
