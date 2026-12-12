extends SceneTree
func _status(m: Node, tag: String) -> void:
	var s := tag + ": "
	for k in m._players:
		var p: AudioStreamPlayer = m._players[k]
		s += "%s[%s %.1fs %ddB] " % [k, "ON" if p.playing else "off", p.get_playback_position(), int(p.volume_db)]
	print(s)
func _initialize() -> void:
	var m: Node = load("res://scripts/Music.gd").new()
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_mood(4)
	for i in 180: await process_frame
	_status(m, "after 3s at mood 4")
	for k in m._players:
		m._players[k].seek(172.3 - 1.0)
	for sec in 5:
		for i in 60: await process_frame
		_status(m, "crossing the end +%ds" % (sec + 1))
	quit()
