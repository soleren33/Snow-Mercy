extends SceneTree
# Keyboard + mouse: Space starts, holding D steers right, A steers left; a mouse drag also steers.
func _key(k: int, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = pressed
	Input.parse_input_event(e)

func _initialize() -> void:
	var run: Node2D = load("res://scenes/Run.tscn").instantiate()
	root.add_child(run)
	for i in 30: await process_frame
	_key(KEY_SPACE, true)
	await process_frame
	_key(KEY_SPACE, false)
	for i in 5: await process_frame
	print("after Space: state = ", run.state)
	_key(KEY_D, true)
	for i in 50: await process_frame
	print("holding D: ball x = ", snappedf(run.bx, 1.0))
	_key(KEY_D, false)
	_key(KEY_A, true)
	for i in 90: await process_frame
	print("holding A: ball x = ", snappedf(run.bx, 1.0))
	_key(KEY_A, false)
	quit()
