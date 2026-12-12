extends RefCounted

# @ Xiaohe, & Ayu, = rollers for freight only.
const MAPS = [
	[
		"#########",
		"#   #   #",
		"#@$.    #",
		"#########",
		"#   #   #",
		"#&$    .#",
		"#########",
	],
	[
		"#########",
		"#   #   #",
		"##  #   #",
		"# &$= .@#",
		"##  #   #",
		"#   #   #",
		"#########",
	],
	[
		"#########",
		"#   #  @#",
		"#   #   #",
		"#&$==.  #",
		"#  ##   #",
		"#   #   #",
		"#########",
	],
	[
		"#########",
		"#  ##  .#",
		"#   #   #",
		"#&$==   #",
		"#   #  @#",
		"#  ##   #",
		"#########",
	],
	[
		"#########",
		"#   #  @#",
		"# $== . #",
		"# & #   #",
		"# $== . #",
		"#   #   #",
		"#########",
	],
	[
		"#########",
		"#   # . #",
		"# $==   #",
		"# & #  @#",
		"# $== . #",
		"#   #   #",
		"#########",
	],
]

const NAMES = ["两把钥匙","隔岸递灯","站在光后","转过街角","两艘晚船","留一盏灯"]
const LINES = [
	["小禾：那边的箱子，能帮我一把吗？","阿榆：好啊。钥匙你一把，我一把。"],
	["阿榆：别走开，替我接住这盏灯。","小禾：接住了。你看，水里也亮了一盏。"],
	["小禾：这回，得换个地方等你。","阿榆：你总知道该站在哪儿。"],
	["阿榆：拐弯那段就交给你啦。","小禾：巷子尽头，是我小时候的家。"],
	["小禾：还有两艘船没靠岸。","阿榆：船上的人看见灯了，在挥手呢。"],
	["阿榆：最后这盏，给谁留的？","小禾：给收工最晚的修灯师。一起走吧。"]
]
const DELTA = [1,-1,-9,9,0]
const KEYS = ["R","L","U","D","X"]
var board: String
var initial: Vector4i
var goals: Array[int] = []

func _init(index: int):
	board = "".join(MAPS[index])
	initial = Vector4i(board.find("@"),board.find("&"),board.find("$"),-1)
	initial.w = board.find("$",initial.z+1)
	for i in 63:
		if board[i] == ".":
			goals.append(i)

func complete(state: Vector4i) -> bool:
	return state.z in goals and (state.w < 0 or state.w in goals)

func clear_for_crate(i: int, state: Vector4i) -> bool:
	return board[i] != "#" and i != state.x and i != state.y and i != state.z and i != state.w

# The first two coordinates are the two heroines, the others preserve crate identity.
func move(state: Vector4i, who: int, d: int) -> Vector4i:
	var j = state[who]+d
	if j == state[1-who] or board[j] == "#" or board[j] == "=":
		return state
	if j == state.z or j == state.w:
		var h = j+d
		if not clear_for_crate(h,state):
			return state
		if who == 1:
			while clear_for_crate(h+d,state):
				h += d
		state[2 if j == state.z else 3] = h
	state[who] = j
	return state

# Breadth-first search from the live position. Expansion is budgeted by the caller.
class Search:
	var seen = [{},{}]
	var queue = []
	var cursor = 0
	var rules
	var answer = -1
	var finished = false

	func _init(model, start: Vector4i, active: int):
		rules = model
		enqueue(start,active,-1)

	func enqueue(s: Vector4i, active: int, first: int):
		if s.w >= 0 and s.z > s.w:
			var temp = s.z
			s.z = s.w
			s.w = temp
		if not seen[active].has(s):
			seen[active][s] = true
			queue.append([s,active,first])

	func run(budget_usec: int):
		var until = Time.get_ticks_usec()+budget_usec
		while not finished and cursor < queue.size():
			var row = queue[cursor]
			cursor += 1
			for k in 5:
				var first = k if row[2] < 0 else row[2]
				if k == 4:
					enqueue(row[0],1-row[1],first)
					continue
				var after = rules.move(row[0],row[1],rules.DELTA[k])
				if after == row[0]:
					continue
				if rules.complete(after):
					answer = first
					finished = true
					return
				enqueue(after,row[1],first)
			if Time.get_ticks_usec() >= until:
				break
		finished = finished or cursor == queue.size()
