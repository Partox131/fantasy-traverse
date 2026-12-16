class_name ActionMusic
extends AudioStreamPlayer
## Background music for the test room, loaded at run time from a file next to
## the game (music.mp3 or music.ogg beside the .exe, or in the project folder
## when run from the editor). The track is not part of the repository: drop
## any file there to try it. It starts at LOOP_START and loops from the end
## back to LOOP_START. No file, no music.

const T := preload("res://action/action_tuning.gd")
const FILE_NAMES: Array[String] = ["music.mp3", "music.ogg"]

var source_path: String = ""


func _ready() -> void:
	bus = &"Master"
	volume_db = T.MUSIC_VOLUME_DB
	var s := load_track(search_dirs())
	if s:
		stream = s
		play(T.MUSIC_LOOP_START)


## Folders to look in, in order: next to the .exe, then the project folder.
static func search_dirs() -> Array[String]:
	var dirs: Array[String] = [OS.get_executable_path().get_base_dir()]
	if OS.has_feature("editor") or not OS.has_feature("template"):
		dirs.append(ProjectSettings.globalize_path("res://"))
	return dirs


## The first music file found in dirs, set to loop from LOOP_START; null if none.
func load_track(dirs: Array[String]) -> AudioStream:
	for dir in dirs:
		for name in FILE_NAMES:
			var path := dir.path_join(name)
			if not FileAccess.file_exists(path):
				continue
			var s: AudioStream = null
			if name.ends_with(".mp3"):
				s = AudioStreamMP3.load_from_file(path)
			else:
				s = AudioStreamOggVorbis.load_from_file(path)
			if s == null:
				continue
			s.loop = true
			s.loop_offset = minf(T.MUSIC_LOOP_START, maxf(s.get_length() - 1.0, 0.0))
			source_path = path
			return s
	return null


func set_enabled(on: bool) -> void:
	if stream == null:
		return
	if on and not playing:
		play(stream.loop_offset)
	elif not on:
		stop()
