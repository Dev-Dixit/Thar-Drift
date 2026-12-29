extends SceneTree
## Turns the short sounds that tools/make_audio.py left in build/sounds into
## packed resources. Starting one costs 0.06 ms, an .ogg file costs 0.6 ms on a
## computer and several on a phone, and a landing starts five of them at once.
##   godot --headless --path . --script res://tools/pack_sounds.gd

const FROM: String = "res://build/sounds/"
const TO: String = "res://audio/files/"


func _initialize() -> void:
	var count: int = 0
	for file: String in DirAccess.get_files_at(FROM):
		if not file.ends_with(".wav"):
			continue
		# Mode 2 is Quite OK Audio, about a fifth of the size.
		var sound: AudioStreamWAV = AudioStreamWAV.load_from_file(FROM + file, {"compress/mode": 2})
		if sound == null or ResourceSaver.save(sound, TO + file.get_basename() + ".res") != OK:
			printerr("ERROR: could not pack " + file)
			quit(1)
			return
		count += 1
	print("%d sounds packed" % count)
	quit()
