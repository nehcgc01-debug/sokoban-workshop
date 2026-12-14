extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	change_scene_to_file("res://spring/book.tscn")
	await scene_changed
	var m = current_scene
	var actor = m.actor
	var music = root.get_node("MusicService")
	m.set_process(false)
	m.restart()
	assert(actor.pose_for(m,0) == actor.STAND)
	m._process(2.0)
	assert(actor.pose_for(m,0) == actor.REST and actor.pose_for(m,1) == actor.STAND)
	m._process(1.1)
	assert(actor.pose_for(m,0) == actor.STAND and actor.pose_for(m,1) == actor.REST)
	m.toggle()
	m.step("R")
	m._process(m.duration*0.5)
	assert(actor.pose_for(m,0) == actor.TUG and actor.facing[0] == -1)
	m.undo()
	assert(actor.pose_for(m,0) == actor.STAND and actor.facing[0] == 1)
	m.step("R",true)
	m._process(m.duration*0.5)
	assert(actor.pose_for(m,0) == actor.TUG and actor.facing[0] == -1 and not m.armed)
	m.undo()
	m.open_page(4)
	m.step("R")
	m._process(m.duration*0.12)
	assert(actor.pose_for(m,0) == actor.PASS)
	m._process(m.duration*0.38)
	assert(actor.pose_for(m,0) == actor.STRIDE)
	m._process(m.duration)
	assert(actor.pose_for(m,0) == actor.STAND)
	m.open_page(6)
	m.step("R")
	m._process(m.duration*0.35)
	assert(actor.pose_for(m,1) == actor.PUSH and actor.facing[1] == 1)
	m._process(m.duration)
	assert(actor.pose_for(m,1) == actor.CHEER)
	m._process(1.2)
	assert(actor.pose_for(m,1) == actor.STAND)
	music._process(2.0)
	var song = music.destination
	m.restart()
	assert(song == music.destination)
	m.open_page(0)
	music._process(0.4)
	assert(music.mix[song] > 0.0 and music.mix[music.destination] > 0.0)
	music.toggle_mute()
	m.open_page(1)
	music._process(0.3)
	var power = 0.0
	for voice in music.mix:
		assert(voice.volume_db <= -79)
		power += music.mix[voice]
	assert(is_equal_approx(power,1.0))
	music.toggle_mute()
	music.set_volume(0.25)
	var songs = {}
	for i in 19:
		music.select_letter(i)
		var stream = music.destination.stream
		assert(stream.loop and stream.get_length() > 30)
		assert(not songs.has(stream.resource_path))
		songs[stream.resource_path] = true
	music._process(2.0)
	assert(music.mix.size() == 2 and music.mix[music.player] == 0)
	assert(is_equal_approx(db_to_linear(music.destination.volume_db),0.25))
	m.leave()
	await scene_changed
	music._process(2.0)
	assert(music.cue == -1 and music.destination == music.player and music.mix.size() == 1)
	await create_timer(0.8).timeout
	print("SPRING MOTION TESTS PASSED")
	root.get_node("GameState").request_quit()
