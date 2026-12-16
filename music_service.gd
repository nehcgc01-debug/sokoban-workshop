extends Node
## Keep the menu music position while crossfading to and from chapter scores.
signal changed
const SETTINGS_PATH = "user://music_settings.cfg"
const Mirror = preload("res://web_mirror.gd")
var volume := 0.35
var muted := false
var player: AudioStreamPlayer
var cue := -1
var destination: AudioStreamPlayer
var mix := {}
var shutting_down := false
const FADE_SECONDS = 1.25

func _ready() -> void:
	var cfg = ConfigFile.new()
	var ok = cfg.load(SETTINGS_PATH) == OK
	if not ok and Mirror.available() and Mirror.has_text(SETTINGS_PATH):
		ok = cfg.parse(Mirror.get_text(SETTINGS_PATH)) == OK
	if ok:
		var v = cfg.get_value("music", "volume", 0.35)
		if v is float or v is int:
			volume = clampf(float(v), 0.0, 1.0)
		var m = cfg.get_value("music", "muted", false)
		if m is bool:
			muted = m
	player = AudioStreamPlayer.new()
	add_child(player)
	var stream = load("res://music/forget_me_not_in_f_major_looped.ogg") as AudioStreamOggVorbis
	stream.loop = true
	player.stream = stream
	mix[player] = 1.0
	destination = player
	set_process(false)
	_apply()
	# Avoid a known OGG playback teardown leak in headless Dummy-audio tests.
	if DisplayServer.get_name() != "headless":
		player.play()
		_apply()

func _apply() -> void:
	# Menu UI experiment: muting also drops the gain, because Godot ignores stream_paused on a player
	# that is not playing yet (seen on 4.6.3 headless); silence must not depend on play order.
	for voice in mix:
		var gain = volume * sqrt(mix[voice])
		voice.volume_db = -80.0 if muted or gain <= 0.0001 else linear_to_db(gain)
		voice.stream_paused = muted or (voice == player and mix[voice] == 0.0)

func select_letter(index: int) -> void:
	if shutting_down or index == cue:
		return
	if index == -1:
		destination = player
	else:
		var song = load("res://spring/music/letter_%02d.ogg" % (index+1)) as AudioStreamOggVorbis
		if not song:
			return
		var voice = AudioStreamPlayer.new()
		add_child(voice)
		voice.stream = song
		voice.volume_db = -80.0
		mix[voice] = 0.0
		destination = voice
		if DisplayServer.get_name() != "headless":
			voice.play()
	cue = index
	_apply()
	set_process(true)

# Fade in power, so skipping quickly across several letters never stacks
# multiple full-volume loops. Retire old streams once they are silent.
func _process(delta: float) -> void:
	var remaining = 1.0 - mix[destination]
	var ratio = minf(1.0, delta / (FADE_SECONDS * remaining)) if remaining > 0.0 else 1.0
	for voice in mix.keys():
		if voice == destination:
			mix[voice] = lerpf(mix[voice],1.0,ratio)
		else:
			mix[voice] *= 1.0-ratio
			if voice != player and mix[voice] <= 0.0:
				_stop_voice(voice)
				voice.queue_free()
				mix.erase(voice)
	_apply()
	if ratio == 1.0:
		set_process(false)

func _save() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("music", "volume", volume)
	cfg.set_value("music", "muted", muted)
	if cfg.save(SETTINGS_PATH) == OK and Mirror.available():
		Mirror.set_text(SETTINGS_PATH, FileAccess.get_file_as_string(SETTINGS_PATH))

func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	_apply()
	_save()
	changed.emit()

func toggle_mute() -> void:
	muted = not muted
	_apply()
	_save()
	changed.emit()

func label_text() -> String:
	return "音乐：关" if muted else "音乐：开"

func _stop_voice(voice: AudioStreamPlayer) -> void:
	# A retired crossfade voice may still be draining when the window closes.
	AudioService.track_playback(voice)
	voice.stop()
	voice.stream = null

func begin_shutdown() -> void:
	if shutting_down:
		return
	shutting_down = true
	set_process(false)
	# Include dynamically added players, even outside the current crossfade.
	for voice in find_children("*", "AudioStreamPlayer", true, false):
		_stop_voice(voice)
	mix.clear()

func _exit_tree() -> void:
	begin_shutdown()
