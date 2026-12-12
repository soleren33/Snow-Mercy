extends SceneTree
# godot --headless --path . -s tools/bake_sfx.gd : renders Sfx.gd's synthesized sounds ONCE into assets/audio/sfx/*.wav, so the game never synthesizes at run time
# (a synthesized "fall" is ~260k math calls: on the single-threaded web build that stalls a frame, the music starves and crackles).
func _initialize() -> void:
	var sfx = load("res://scripts/Sfx.gd").new()
	for nm in ["thud", "crunch", "whoosh", "ouch", "ding", "pop", "scream", "fall"]:
		var w: AudioStreamWAV = sfx._make(nm)
		var path := "res://assets/audio/sfx/%s.wav" % nm
		var err := w.save_to_wav(ProjectSettings.globalize_path(path))
		print("BAKE ", nm, " ", w.data.size(), " bytes  err=", err)
	quit()
