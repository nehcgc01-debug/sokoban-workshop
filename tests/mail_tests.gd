extends "res://tests/test_tree.gd"

func _initialize():
	call_deferred("run")

func run():
	var mail = load("res://mail.tscn").instantiate()
	root.add_child(mail)
	await process_frame
	for i in 8:
		mail.start(i)
		assert(mail.buttons[i].size.x <= 44)
		var path = mail.ROUTES[i]
		mail.help()
		assert(mail.hint.contains("下一步"))
		for key in path:
			mail.step(key)
		assert(mail.won and mail.history.size() == path.length())
		mail.undo()
		assert(not mail.won)
		mail.step(path.right(1))
		assert(mail.won)
		await process_frame
	var saved = ConfigFile.new()
	assert(saved.load(mail.FILE) == OK)
	for i in 8:
		assert(saved.get_value("moves",str(i)) == mail.ROUTES[i].length())
	mail.queue_free()
	await create_timer(0.8).timeout
	print("MAIL TESTS PASSED")
	finish_tests()
