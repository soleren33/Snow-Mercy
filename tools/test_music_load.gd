extends SceneTree
func _initialize() -> void:
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 20: await process_frame
	var m = run.music
	var ok := 0
	for t in ["calm", "beat", "pulse", "lift"]:
		var st = load("res://assets/audio/music/snowball_serenade/tier_%s.ogg" % t)
		if st != null and st.get_length() > 170.0: ok += 1
	print("MUSIC tiers loaded with full length: ", ok, " of 4  | idx ", m._idx.size(), " | wind ", load("res://assets/audio/ambience/wind_late.ogg").get_length())
	quit()
