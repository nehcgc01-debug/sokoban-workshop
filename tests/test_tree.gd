extends SceneTree
## Keep the suite's exit status and bypass interactive draft prompts.
var _finishing := false
var _exit_code := 0

func finish_tests(code: int = 0) -> void:
	if code != 0:
		_exit_code = code
	if _finishing:
		return
	_finishing = true
	# The storage suite finishes in _initialize(), before autoloads enter the tree.
	var state = root.get_node("GameState")
	if not state.is_inside_tree():
		await process_frame
	await state.shutdown_audio()
	quit(_exit_code)
