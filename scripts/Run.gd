extends Node2D
# Snow Mercy: roll a snowball down a 4,000 m mountain. It grows as you go. Smash what you have outgrown, go round what you haven't, eat hikers and skiers,
# thread the gates, hit the boost pads, jump the ramps, and never stay wedged: an avalanche is right behind you.
const Art := preload("res://scripts/Art.gd")
const Fx := preload("res://scripts/Fx.gd")
const SfxScript := preload("res://scripts/Sfx.gd")
const MusicScript := preload("res://scripts/Music.gd")
const PortalScript := preload("res://scripts/Portal.gd")
const HudScript := preload("res://scripts/RunHud.gd")
const AnalyticsScript := preload("res://scripts/Analytics.gd")
const BackdropScript := preload("res://scripts/Backdrop.gd")

const W := 720.0
const H := 1280.0
const BALL_SY := 380.0            # where the ball sits on screen
const FIELD_L := 56.0
const FIELD_R := 664.0
const R0 := 18.0
const R_CAP := 96.0
const MOUNTAIN_M := 4000
const SKIER_SCALE := 0.88       # v0.5: was 1.05, which made skiers tower over a young snowball (it starts at radius 18)
const FINISH_Y := 80000.0         # 20 px per metre
const STUCK_MAX := 2.0
const SAVE_PATH := "user://frosty_run.json"
# kind: [strength (ball radius needed to smash it), collision radius, growth when eaten, bonus points]
const KIND := {
	"sapling": [0.0, 10.0, 1.2, 5], "pine": [22.0, 14.0, 2.0, 12], "bigpine": [40.0, 22.0, 4.0, 25],
	"rock": [34.0, 24.0, 3.0, 20], "boulder": [58.0, 38.0, 6.0, 45], "cabin": [74.0, 50.0, 10.0, 90],
	"giant": [200.0, 56.0, 0.0, 0], "roller": [58.0, 30.0, 6.0, 60],
	"hiker": [0.0, 12.0, 2.5, 15], "skier": [0.0, 12.0, 4.0, 30], "sled": [36.0, 26.0, 8.0, 60], "gnome": [0.0, 13.0, 5.0, 80],
}

var state := "title"            # title, countdown, run, paused, over
var dist := 0.0
var bx := 360.0
var bvx := 0.0
var r := R0
var sp := 0.0
var air := 0.0
var air_dur := 0.9
var stuck_t := 0.0
var wedged := false
var crash_cd := 0.0
var boost_t := 0.0
var target_x := 360.0
var grab_x := 0.0
var grab_bx := 0.0
var touching := false
var roll := 0.0
var bonus := 0
var combo := 0
var combo_t := 0.0
var wind := 0.0
var gust := 1.0
var t_run := 0.0
var best := 0
var best_m := 0
var over_reason := ""
var av_y := -800.0
var av_gap := 9999.0
var ents: Array = []
var trail: Array = []
var events: Array = []
var stat_eaten := 0
var stat_smashed := 0
var kills := {}
var stat_gates := 0
var stat_ramps := 0
var stat_top := 0.0
var stat_biggest := R0
var won := false
var _finish_added := false
var _next_gen := 700.0
var _next_edge := 0.0
var _biome_t := 0.0
var _shake := 0.0
var field: Node2D
var ball_node: Node2D
var camera: Camera2D
var slope: ColorRect
var slope_mat: ShaderMaterial
var snow_back: ColorRect
var snow_front: ColorRect
var vig: ColorRect
var hud: CanvasLayer
var sfx: Node
var music: Node
var font: Font
var _last_mood := -1
var count_t := 0.0
var demo := false
var fade_rect: ColorRect
var _fading := false
var _ad_hold := false        # waiting for an ad between runs (portal build)
var _ad_cancelled := false
var _ad_layer: CanvasLayer
var _ad_label: Label
var _ad_continue: Button
var _ad_slow_id := 0
var landscape_touch := false
var _land_t := 0.0
var spray: CPUParticles2D
var sfx_on := true
var music_on := true
var absorbs: Array = []
var pulse := 0.0
var falling := false
var fall_t := 0.0
var _scream_cd := 0.0
var runs := 0
var total_eaten := 0
var analytics: Node
var portal: Node
var days_since := -1
var quality := 0
var hq := false                 # v0.5: the high-quality tier (4x anti-aliasing): on a big desktop window, off again if the frame rate sags
var _hq_checked := false
var _q_t := 0.0
var _q_acc := 0.0
var _q_n := 0
var _perf_sent := false
var _run_clock := 0.0

func _ready() -> void:
	randomize()
	call_deferred("_debug_label")
	if PORTAL_AUTOSTART and OS.has_feature("crazygames"):
		call_deferred("_portal_autostart")
	# on a phone in a browser, draw the game at its own 720x1280 and scale it up: far fewer pixels to fill
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	font = FontVariation.new()
	font.base_font = load("res://assets/fonts/Alegreya-VariableFont_wght.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): 800}
	_load()
	camera = Camera2D.new()
	camera.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
	add_child(camera)
	sfx = SfxScript.new()
	add_child(sfx)
	music = MusicScript.new()
	add_child(music)
	portal = PortalScript.new()
	add_child(portal)
	portal.ad_started.connect(_on_ad_started)
	portal.ad_finished.connect(_on_ad_finished)
	portal.mute_changed.connect(func(_m): _apply_settings())
	portal.status.connect(_on_portal_status)
	call_deferred("_sync_portal_data")
	analytics = AnalyticsScript.new()
	add_child(analytics)
	var cl := CanvasLayer.new()
	cl.layer = -10
	add_child(cl)
	slope = ColorRect.new()
	slope.set_anchors_preset(Control.PRESET_FULL_RECT)
	slope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slope_mat = ShaderMaterial.new()
	slope_mat.shader = load("res://assets/shaders/slope.gdshader")
	slope.material = slope_mat
	cl.add_child(_half_res(slope, false))
	field = Node2D.new()
	field.draw.connect(_draw_field)
	add_child(field)
	ball_node = Node2D.new()
	ball_node.draw.connect(_draw_ball)
	ball_node.z_index = 50
	field.add_child(ball_node)
	spray = CPUParticles2D.new()
	spray.texture = Fx.soft()
	spray.local_coords = false
	spray.amount = 46
	spray.lifetime = 0.65
	spray.direction = Vector2(0, -1)
	spray.spread = 80.0
	spray.initial_velocity_min = 90.0
	spray.initial_velocity_max = 260.0
	spray.gravity = Vector2(0, 260)
	spray.emitting = false
	var sg := Gradient.new()
	sg.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(0.9, 0.95, 1.0, 0.0)])
	sg.offsets = PackedFloat32Array([0.0, 1.0])
	spray.color_ramp = sg
	ball_node.add_child(spray)
	snow_back = _snow_layer(-6)
	snow_front = _snow_layer(5)
	var vl := CanvasLayer.new()
	vl.layer = 8
	add_child(vl)
	vig = ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = load("res://assets/shaders/vignette.gdshader")
	vig.material = vm
	vl.add_child(vig)
	var fl := CanvasLayer.new()
	fl.layer = 9
	add_child(fl)
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.02, 0.04, 0.12)
	fade_rect.modulate.a = 0.0
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade_rect)
	hud = HudScript.new()
	add_child(hud)
	hud.play.connect(_go_play)
	hud.again.connect(_go_play)
	hud.restart.connect(_go_play)
	hud.menu.connect(func():
		analytics.track("quit_to_menu", {"from": state})
		_go_title())
	hud.resume.connect(toggle_pause)
	hud.toggle_fullscreen.connect(_toggle_fullscreen)
	hud.share.connect(_on_share)
	hud.share_png.connect(_on_share_png)
	hud.toggle_sfx.connect(func(): sfx_on = not sfx_on; _apply_settings(); _save())
	hud.toggle_music.connect(func(): music_on = not music_on; _apply_settings(); _save())
	get_viewport().size_changed.connect(_on_resize)
	_on_resize()
	_bake_sprites()
	_apply_settings()
	hud.set_phone(_is_phone_web(), _is_ios_web())
	to_title()
	analytics.track("session_start", {"returning": runs > 0, "days_since": days_since, "phone": _is_phone_web()})
	_debug_hide()

func _snow_layer(layer_n: int) -> ColorRect:
	var rr := ColorRect.new()
	rr.set_anchors_preset(Control.PRESET_FULL_RECT)
	rr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/snow.gdshader")
	m.set_shader_parameter("noise_tex", Fx.noise())
	m.set_shader_parameter("flake_detail", 0.0)
	rr.material = m
	if layer_n == -6:
		return rr            # the far snow sheet is dropped on purpose (cost); the material stays so the biome code can still set it
	var cl := CanvasLayer.new()
	cl.layer = layer_n
	add_child(cl)
	cl.add_child(_half_res(rr, true))
	return rr

# v0.5.4: the snow and the slope shader are drawn at HALF size and scaled up (cheap, but soft on a big PC monitor). Add ?crisp=1 to the page address (web) or run with
# -- --crisp (desktop) to draw them at full size and judge the cost. Off by default on the web: the single-threaded build mixes its sound on the game's thread.
func _bg_shrink() -> int:
	if OS.has_feature("web"):
		return 1 if str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('crisp') || ''")) == "1" else 2
	return 1 if OS.get_cmdline_user_args().has("--crisp") else 2

# ?dbg=1 shows what the browser is doing with the canvas (device pixel ratio, canvas pixels, window size): a blurry game on a PC is usually the browser stretching
# a small canvas, and this line says whether that is happening
# CrazyGames times the load until the first gameplayStart and asks that new players land in gameplay at once (at most one click): in the portal build the
# first run begins by itself, on the same countdown, instead of waiting at the title for PLAY. The title is still there after "Main menu".
const PORTAL_AUTOSTART := false   # false: the CrazyGames build opens on the title like the itch.io one (their rule allows one click). true: the first run starts by itself.
func _portal_autostart() -> void:
	await get_tree().create_timer(0.6).timeout
	if state == "title":
		restart()

func _debug_label() -> void:
	if not OS.has_feature("web"):
		return
	if str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('dbg') || ''")) != "1":
		return
	var cl := CanvasLayer.new()
	cl.layer = 120
	add_child(cl)
	var lb := Label.new()
	lb.position = Vector2(10, 1210)
	lb.add_theme_font_size_override("font_size", 22)
	lb.add_theme_color_override("font_color", Color(1, 1, 0.4))
	lb.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	lb.add_theme_constant_override("outline_size", 6)
	cl.add_child(lb)
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(func():
		var j = JavaScriptBridge.eval("(function(){var c=document.querySelector('canvas');return 'dpr '+window.devicePixelRatio+'  canvas '+c.width+'x'+c.height+'  css '+c.clientWidth+'x'+c.clientHeight+'  inner '+innerWidth+'x'+innerHeight})()")
		lb.text = str(j) + "   godot window " + str(DisplayServer.window_get_size()))
	add_child(t)

# a full-screen shader costs a lot on a phone or in a browser: render it at half size and let it scale up
func _half_res(content: Control, transparent: bool) -> SubViewportContainer:
	var c := SubViewportContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.stretch = true
	c.stretch_shrink = _bg_shrink()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if transparent:
		# a transparent viewport's pixels are premultiplied: blend them that way or the flakes grow dark fringes
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
		c.material = cm
	var vp := SubViewport.new()
	vp.transparent_bg = transparent
	vp.disable_3d = true
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	c.add_child(vp)
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp.add_child(content)
	return c

# trees, rocks and snowbanks are drawn once into little textures and then just stamped (hundreds of polygons a frame become a handful of quads)
var sprites := {}
var sprite_off := {}

func _bake(key: String, size: Vector2, foot: Vector2, painter: Callable) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(ceil(size.x)), int(ceil(size.y)))
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Node2D.new()
	n.draw.connect(func(): painter.call(n))
	vp.add_child(n)
	add_child(vp)
	sprites[key] = vp.get_texture()
	sprite_off[key] = foot

func _bake_sprites() -> void:
	for th in [38, 90, 92, 110, 130, 150]:
		var fh := float(th)
		var sz := Vector2(fh * 0.76 + 16.0, fh * 1.04 + 12.0)
		var foot := Vector2(sz.x * 0.5, fh * 0.92 + 6.0)
		_bake("tree_%d" % th, sz, foot, func(n: Node2D): Art.tree(n, foot, fh, 0.0))
	for rs in [30, 40, 52, 80]:
		for i in 3:
			var s := float(rs)
			var sz2 := Vector2(s * 2.6, s * 1.6)
			var foot2 := Vector2(s * 1.3, s * 1.2)
			var sd := float(i) * 3.1 + 0.7
			_bake("rock_%d_%d" % [rs, i], sz2, foot2, func(n: Node2D): Art.rock(n, foot2, s, sd))
	for bw in [90, 115, 140, 165]:
		var w := float(bw)
		var sz3 := Vector2(w + 20.0, w * 0.2 + 20.0)
		var foot3 := Vector2(w * 0.5 + 10.0, w * 0.2 + 6.0)
		_bake("bank_%d" % bw, sz3, foot3, func(n: Node2D): Art.bank(n, foot3, w))

func _sprite(key: String, p: Vector2, night: float) -> bool:
	if not sprites.has(key):
		return false
	var m := Color(1.0 - 0.55 * night, 1.0 - 0.45 * night, 1.0 - 0.15 * night)
	field.draw_texture(sprites[key], p - Vector2(sprite_off[key]), m)
	return true

func _near(v: float, opts: Array) -> int:
	var best: int = opts[0]
	for o in opts:
		if absf(float(o) - v) < absf(float(best) - v):
			best = o
	return best

func _tree(p: Vector2, h: float, night: float) -> void:
	var key := "tree_%d" % (int(h) if (h == 38.0 or h == 92.0 or h == 150.0) else _near(h, [90, 110, 130, 150]))
	if not _sprite(key, p, night):
		Art.tree(field, p, h, night)

func _rock(p: Vector2, s: float, e: Dictionary, night: float) -> void:
	var key := "rock_%d_%d" % [int(s), int(float(e.get("seed", 0.0))) % 3]
	if not _sprite(key, p, night):
		Art.rock(field, p, s, float(e.get("seed", 0.0)))

func _bank(p: Vector2, w: float, night: float) -> void:
	if not _sprite("bank_%d" % _near(w, [90, 115, 140, 165]), p, night):
		Art.bank(field, p, w)

func _on_resize() -> void:
	var vs := get_viewport().get_visible_rect().size
	slope_mat.set_shader_parameter("rect_px", vs)
	for rr in [snow_back, snow_front]:
		(rr.material as ShaderMaterial).set_shader_parameter("aspect_y", vs.y / vs.x)

func restart() -> void:
	state = "countdown"
	count_t = 3.0
	won = false
	dist = 0.0
	bx = 360.0
	bvx = 0.0
	r = R0
	sp = 0.0
	air = 0.0
	stuck_t = 0.0
	wedged = false
	boost_t = 0.0
	bonus = 0
	combo = 0
	t_run = 0.0
	av_y = -800.0
	av_gap = 9999.0
	events.clear()
	stat_eaten = 0
	stat_smashed = 0
	kills.clear()
	stat_gates = 0
	stat_ramps = 0
	stat_top = 0.0
	stat_biggest = R0
	ents.clear()
	trail.clear()
	absorbs.clear()
	pulse = 0.0
	falling = false
	fall_t = 0.0
	for c in field.get_children():
		if c != ball_node:
			c.queue_free()
	_finish_added = false
	_next_gen = 700.0
	_next_edge = -200.0
	_gen_until(dist + 1900.0)
	_apply_biome(0.0)
	music.new_level(0.0, 0.0)
	_last_mood = -1
	music.duck(false)

func to_title() -> void:
	restart()
	state = "title"
	music.duck(false)

# web only: ?hide=slope,snow,vig,field,hud,fade switches layers off, to measure what each costs
func _debug_hide() -> void:
	if not OS.has_feature("web"):
		return
	var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('hide') || ''")
	var hs: PackedStringArray = String(q).split(",")
	if "slope" in hs:
		slope.get_parent().get_parent().visible = false
	if "snow" in hs:
		snow_front.get_parent().get_parent().visible = false
	if "vig" in hs:
		vig.visible = false
	if "field" in hs:
		field.visible = false
	if "hud" in hs:
		hud.visible = false
	if "fade" in hs:
		fade_rect.visible = false

func _is_phone_web() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("(/Android|iPhone|iPad|iPod|Mobile/i.test(navigator.userAgent)) && (('ontouchstart' in window) || navigator.maxTouchPoints > 0)"))

func _is_ios_web() -> bool:
	if not OS.has_feature("web"):
		return false
	return bool(JavaScriptBridge.eval("/iPhone|iPad|iPod/i.test(navigator.userAgent)"))

func _is_fullscreen() -> bool:

	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

# v0.5: on a big desktop window the code-drawn art is scaled up and its edges show. 4x MSAA on the 2D canvas smooths every polygon and circle; it costs
# nothing at load. Phones and small windows never get it; a frame rate under about 48 fps turns it back off (see the sampler in _process).
func _set_hq(on: bool) -> void:
	hq = on
	Art.hq = on
	get_viewport().msaa_2d = Viewport.MSAA_4X if on else Viewport.MSAA_DISABLED

func _maybe_hq() -> void:
	if _hq_checked:
		return
	_hq_checked = true
	# OFF by default (v0.5.1): on the single-threaded web build the audio is mixed on the same thread as the game, so any extra GPU or CPU load shows up
	# as crackling, spotty music. The mode exists for testing: open the page with ?hq=1 (web) or run with -- --hq (desktop).
	var want := false
	if OS.has_feature("web"):
		want = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('hq') || ''")) == "1"
	else:
		want = OS.get_cmdline_user_args().has("--hq")
	if want and quality == 0:
		_set_hq(true)

func _apply_quality() -> void:
	# level 1: drop the snow sheet, the vignette and most of the spray. level 2: thin out the trees and snowbanks at the edges too.
	if quality >= 1:
		snow_front.get_parent().get_parent().visible = false
		vig.visible = false
		spray.amount = 14

func _toggle_fullscreen() -> void:

	if _is_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		_enter_fullscreen()

# a browser only lets a page lock its orientation once it is fullscreen, and fullscreen needs a tap: so the tap on ROLL does both
func _enter_fullscreen() -> void:
	analytics.track("fullscreen")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if OS.has_feature("web"):
		get_tree().create_timer(0.5).timeout.connect(func(): JavaScriptBridge.eval("try{screen.orientation.lock('portrait').catch(function(){})}catch(e){}"))

func _on_share() -> void:
	analytics.track("share_click", {"score": score()})
	hud.request_share()

func _on_share_png(bytes: PackedByteArray) -> void:
	var text := "I did $%s of damage in Snow Mercy. Can you beat %s?" % [hud._num(hud._damage_total()), hud._num(score())]
	text = text.replace("'", "")
	if OS.has_feature("web"):
		var js := "(function(b64,text){fetch('data:image/png;base64,'+b64).then(function(r){return r.blob();}).then(function(b){var f=new File([b],'snow-mercy-damage.png',{type:'image/png'});var url=(document.referrer||location.href);var dl=function(){var a=document.createElement('a');a.href=URL.createObjectURL(b);a.download='snow-mercy-damage.png';document.body.appendChild(a);a.click();a.remove();};if(navigator.canShare&&navigator.canShare({files:[f]})){navigator.share({files:[f],title:'Snow Mercy',text:text+' '+url}).catch(function(e){if(!e||e.name!=='AbortError'){dl();}});}else{dl();}});})('B64HERE','TEXTHERE');"
		js = js.replace("B64HERE", Marshalls.raw_to_base64(bytes)).replace("TEXTHERE", text)
		JavaScriptBridge.eval(js)
	else:
		var f := FileAccess.open("user://snow_mercy_damage.png", FileAccess.WRITE)
		if f:
			f.store_buffer(bytes)
			OS.shell_open(ProjectSettings.globalize_path("user://"))

func _go_play() -> void:

	if _fading:
		return
	print("Run: play pressed, state=", state, " ad_hold=", _ad_hold, " portal_active=", portal != null and portal.active)
	if _ad_hold:
		return   # PLAY AGAIN pressed twice while the ad wait is on
	if state == "over" and portal != null and portal.active:
		_ad_hold = true   # a separate hold, NOT _fading: the Main menu button must keep working while we wait for an ad
		_ad_cancelled = false
		create_tween().tween_property(fade_rect, "modulate:a", 1.0, 0.16)   # the screen goes dark at once: the wait for the ad never looks like a frozen button
		await portal.midgame_break()
		_ad_hold = false
		_ad_ui_hide()
		if _ad_cancelled or state != "over":
			_ad_cancelled = false
			return   # the player went to the menu meanwhile
	if _is_phone_web() and not _is_fullscreen() and not OS.has_feature("crazygames"):
		_enter_fullscreen()
	_fading = true
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.16)
	tw.tween_callback(func(): restart())
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): _fading = false)

func _go_title() -> void:
	if _fading:
		return
	if _ad_hold and portal != null:
		_ad_cancelled = true
		portal.cancel_break()
	_fading = true
	var tw := create_tween()
	tw.tween_property(fade_rect, "modulate:a", 1.0, 0.16)
	tw.tween_callback(func(): to_title())
	tw.tween_property(fade_rect, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func(): _fading = false)

# the title screen is the game itself: Snow Mercy rolls down the mountain on autopilot and eats the people running from him
func _pilot_x() -> float:
	var best_x := bx
	var best_s := -1.0e9
	for xi in range(100, 621, 40):
		var xx := float(xi)
		var sc := 0.0
		for e in ents:
			if e.y > dist and e.y < dist + 800.0 and KIND.has(e.k):
				var ax: float = absf(float(e.x) - xx)
				var nearness: float = 1.0 + (800.0 - (float(e.y) - dist)) / 250.0
				if float(e.s) > r:
					sc -= nearness / (1.0 + ax / 40.0)
				elif float(e.s) == 0.0:
					sc += 0.9 * nearness / (1.0 + ax / 55.0)
		sc -= absf(xx - bx) * 0.0018
		if sc > best_s:
			best_s = sc
			best_x = xx
	return best_x

func toggle_pause() -> void:

	if state == "run":
		state = "paused"
		analytics.track("pause")
		music.duck(true)
		portal.gameplay_stop()
	elif state == "paused":
		state = "run"
		music.duck(false)
		portal.gameplay_start()

# the screen shown while the game waits for an ad: what is happening, and a way out if an ad that started never reports that it finished
func _ad_ui_build() -> void:
	if _ad_layer != null:
		return
	_ad_layer = CanvasLayer.new()
	_ad_layer.layer = 130
	_ad_layer.visible = false
	add_child(_ad_layer)
	_ad_label = Label.new()
	_ad_label.position = Vector2(0, 560)
	_ad_label.size = Vector2(720, 80)
	_ad_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ad_label.add_theme_font_override("font", font)
	_ad_label.add_theme_font_size_override("font_size", 44)
	_ad_label.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	_ad_layer.add_child(_ad_label)
	_ad_continue = Button.new()
	_ad_continue.text = "Continue"
	_ad_continue.position = Vector2(210, 680)
	_ad_continue.size = Vector2(300, 84)
	_ad_continue.add_theme_font_override("font", font)
	_ad_continue.add_theme_font_size_override("font_size", 40)
	_ad_continue.visible = false
	_ad_continue.pressed.connect(func(): portal.cancel_break())
	_ad_layer.add_child(_ad_continue)

func _on_portal_status(text: String) -> void:
	if not _ad_hold:
		return
	_ad_ui_build()
	_ad_layer.visible = true
	_ad_label.text = text
	if text == "Ad playing":
		# an ad that started but never says it is finished: offer a way on after 10 s
		_ad_slow_id += 1
		var my := _ad_slow_id
		get_tree().create_timer(10.0).timeout.connect(func():
			if my == _ad_slow_id and _ad_hold and portal.in_ad and _ad_continue != null:
				_ad_continue.visible = true)

func _ad_ui_hide() -> void:
	_ad_slow_id += 1
	if _ad_layer != null:
		_ad_layer.visible = false
		_ad_continue.visible = false

func _on_ad_started() -> void:
	sfx.muted = true
	music.enabled = false

func _on_ad_finished() -> void:
	_apply_settings()

func _apply_settings() -> void:
	var pm: bool = portal != null and (portal.in_ad or portal.portal_mute())
	sfx.muted = pm or not sfx_on
	music.enabled = music_on and not pm
	hud.set_toggles(sfx_on, music_on)

# the portal build: once the SDK is up, take the saved progress it holds (a logged-in player's other device) and keep the better of the two
func _sync_portal_data() -> void:
	if portal == null or not portal.active:
		return
	if not portal.ready_sdk:
		await portal.sdk_ready
	var txt: String = portal.load_data("run")
	if txt == "":
		_save()   # nothing there yet: seed it with what this device has
		return
	var j = JSON.parse_string(txt)
	if j is Dictionary:
		best = maxi(best, int(j.get("best", 0)))
		best_m = maxi(best_m, int(j.get("best_m", 0)))
		runs = maxi(runs, int(j.get("runs", 0)))
		total_eaten = maxi(total_eaten, int(j.get("eaten", 0)))
		sfx_on = bool(j.get("sfx", sfx_on))
		music_on = bool(j.get("music", music_on))
		_apply_settings()
		_save()

func _load() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary:
			best = int(j.get("best", 0))
			best_m = int(j.get("best_m", 0))
			sfx_on = bool(j.get("sfx", true))
			music_on = bool(j.get("music", true))
			runs = int(j.get("runs", 0))
			total_eaten = int(j.get("eaten", 0))
			var ld := int(j.get("last_day", 0))
			if ld > 0:
				days_since = int(Time.get_unix_time_from_system() / 86400.0) - ld

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		var txt := JSON.stringify({"best": best, "best_m": best_m, "sfx": sfx_on, "music": music_on, "runs": runs, "eaten": total_eaten, "last_day": int(Time.get_unix_time_from_system() / 86400.0)})
		f.store_string(txt)
		if portal != null:
			portal.save_data("run", txt)   # the same progress, through the CrazyGames Data module (no-op outside the portal build)

func meters() -> int:
	return int(dist / 20.0)

func score() -> int:
	return meters() + bonus

# ---------- input ----------
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_M:
			sfx_on = not sfx_on
			_apply_settings()
			_save()
			return
		if ev.keycode == KEY_F:
			if not OS.has_feature("crazygames"):   # no custom fullscreen on CrazyGames
				_toggle_fullscreen()
			return
		if ev.keycode == KEY_ESCAPE or ev.keycode == KEY_P:
			toggle_pause()
			return
		if ev.keycode == KEY_SPACE or ev.keycode == KEY_ENTER:
			if state == "title" or state == "over":
				_go_play()
			elif state == "paused":
				toggle_pause()
			return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = make_input_local(ev).position
		touching = ev.pressed
		if ev.pressed:
			grab_x = p.x
			grab_bx = bx
	elif ev is InputEventMouseMotion and touching and state == "run":
		var p2: Vector2 = make_input_local(ev).position
		target_x = clampf(grab_bx + (p2.x - grab_x) * 1.4, FIELD_L, FIELD_R)

func _start() -> void:
	_maybe_hq()
	if portal != null: portal.gameplay_start()
	state = "run"
	_run_clock = 0.0
	_perf_sent = false
	if analytics != null:
		analytics.track("run_start", {"run_no": runs + 1})
	sp = 260.0
	target_x = bx

# ---------- generation ----------
func _gen_until(limit: float) -> void:
	while _next_gen < limit and _next_gen < FINISH_Y - 1000.0:
		var dm := _next_gen / 20.0
		var diff := clampf(dm / 2400.0, 0.0, 1.0)
		_make(_pick(dm), _next_gen, diff)
		_next_gen += randf_range(300.0, 440.0) - 120.0 * diff
	if not _finish_added and limit > FINISH_Y - 200.0:
		_finish_added = true
		ents.append({"k": "finish", "x": 360.0, "y": FINISH_Y, "t": 0.0})
	while _next_edge < limit:
		ents.append({"k": "edge", "x": randf_range(6.0, 40.0), "y": _next_edge + randf_range(-20.0, 20.0), "h": randf_range(90.0, 150.0), "t": 0.0})
		ents.append({"k": "edge", "x": randf_range(680.0, 714.0), "y": _next_edge + randf_range(-20.0, 20.0), "h": randf_range(90.0, 150.0), "t": 0.0})
		ents.append({"k": "bank", "x": randf_range(34.0, 70.0), "y": _next_edge + randf_range(-30.0, 30.0), "w": randf_range(90.0, 160.0), "t": 0.0})
		ents.append({"k": "bank", "x": randf_range(650.0, 686.0), "y": _next_edge + randf_range(-30.0, 30.0), "w": randf_range(90.0, 160.0), "t": 0.0})
		_next_edge += randf_range(70.0, 100.0)

func _pick(dm: float) -> String:
	var opts := [["trees", 3.2], ["drift", 1.1], ["gnomes", 0.7]]
	if dm > 30.0:
		opts.append(["crowd", 1.8])
		opts.append(["crowd", 1.0])
	if dm > 40.0:
		opts.append(["hiker", 2.4])
		opts.append(["boost", 1.0])
	if dm > 100.0:
		opts.append(["rocks", 2.4])
	if dm > 160.0:
		opts.append(["skier", 1.5])
		opts.append(["ramp", 1.2])
		opts.append(["gates", 1.6])
	if dm > 300.0:
		opts.append(["bare", 1.1])
		opts.append(["rockslide", 1.5])
	if dm > 400.0:
		opts.append(["ice", 1.0])
	if dm > 450.0:
		opts.append(["cliff", 1.5])
	if dm > 500.0:
		opts.append(["sled", 1.8])
	if dm > 600.0:
		opts.append(["ridge", 1.6])
	if dm > 700.0:
		opts.append(["cabin", 1.0])
	var tot := 0.0
	for o in opts:
		tot += float(o[1])
	var x := randf() * tot
	for o in opts:
		x -= float(o[1])
		if x <= 0.0:
			return String(o[0])
	return "trees"

func _ent(k: String, x: float, y: float) -> Dictionary:
	var spec: Array = KIND.get(k, [0.0, 10.0, 0.0, 0])
	var e := {"k": k, "x": x, "y": y, "s": spec[0], "er": spec[1], "gain": spec[2], "pts": spec[3], "vx": 0.0, "vy": 0.0, "t": randf() * 6.0, "seed": randf() * 10.0, "gone": false}
	ents.append(e)
	return e

func _make(pat: String, y0: float, diff: float) -> void:
	var rest := minf(r + 20.0, R_CAP)
	var gap := maxf(120.0, 1.5 * rest + 36.0)
	var safe := randf_range(FIELD_L + gap * 0.5 + 10.0, FIELD_R - gap * 0.5 - 10.0)
	match pat:
		"trees", "rocks":
			var n := 5 + int(diff * 5.0)
			for i in n:
				var x := randf_range(FIELD_L + 10.0, FIELD_R - 10.0)
				if absf(x - safe) < gap * 0.5:
					continue
				var y := y0 + randf_range(-80.0, 80.0)
				if pat == "trees":
					var q := randf()
					_ent("sapling" if q < 0.3 else ("pine" if q < 0.7 - diff * 0.1 else "bigpine"), x, y)
				else:
					var q2 := randf()
					_ent("giant" if (diff > 0.2 and q2 < 0.22) else ("rock" if q2 > 0.25 + 0.4 * diff else "boulder"), x, y)
		"ridge":
			# a wall of unsmashable rock across the mountain with one gap: thread it
			var gw := 2.0 * minf(r + 25.0, R_CAP) * 0.9 + 56.0
			var xg := randf_range(FIELD_L + gw * 0.5 + 40.0, FIELD_R - gw * 0.5 - 40.0)
			var xx := 30.0
			while xx < W - 20.0:
				if absf(xx - xg) >= gw * 0.5 + 56.0:
					_ent("giant", xx, y0)
				xx += 100.0
		"rockslide":
			var side := randf() < 0.5
			for i in 2 + int(diff * 2.0):
				var e := _ent("roller", -30.0 if side else W + 30.0, y0 + i * 230.0)
				e.vx = randf_range(150.0, 230.0) * (1.0 if side else -1.0)
				e.vy = randf_range(260.0, 380.0)
				side = not side
		"crowd":
			for i in 6 + randi() % 5:
				var cp := _ent("hiker" if randf() < 0.75 else "skier", randf_range(100.0, 620.0), y0 + randf_range(-60.0, 260.0))
				cp.vx = 0.0
				cp.vy = 0.0
		"cliff":
			var cgw := 2.0 * minf(r + 25.0, R_CAP) * 0.9 + 120.0
			var cxg := randf_range(FIELD_L + cgw * 0.5 + 20.0, FIELD_R - cgw * 0.5 - 20.0)
			ents.append({"k": "cliff", "x": cxg, "y": y0, "w": cgw, "h": 230.0, "t": 0.0})
			if randf() < 0.5:
				_ent("ramp", randf_range(160.0, 560.0), y0 - 430.0).er = 36.0
			var cy0: float = y0
			ents = ents.filter(func(e): return e.k == "edge" or e.k == "bank" or e.k == "cliff" or e.k == "ramp" or e.y < cy0 - 50.0 or e.y > cy0 + 290.0)
			_next_gen += 320.0
		"hiker":
			for i in 1 + randi() % 2:
				var from_left := randf() < 0.5
				var e2 := _ent("hiker", -20.0 if from_left else W + 20.0, y0 + i * 90.0)
				e2.vx = randf_range(50.0, 80.0) * (1.0 if from_left else -1.0)
		"skier":
			var e3 := _ent("skier", randf_range(150.0, 570.0), y0)
			e3.vy = randf_range(280.0, 380.0)
		"sled":
			var from_left2 := randf() < 0.5
			for i in 1 + int(diff * 2.0):
				var e4 := _ent("sled", (-40.0 if from_left2 else W + 40.0), y0 + i * 160.0)
				e4.vx = randf_range(380.0, 480.0) * (1.0 if from_left2 else -1.0)
		"ramp":
			var rx := randf_range(160.0, 560.0)
			_ent("ramp", rx, y0).er = 36.0
			for i in 4:
				_ent("gnome" if i == 2 else "sapling", rx + (i - 1.5) * 8.0, y0 + 260.0 + i * 70.0)
		"gnomes":
			var gx := randf_range(150.0, 570.0)
			for i in 3:
				_ent("gnome" if i == 1 else "hiker", gx + (i - 1) * 60.0, y0 + i * 50.0)
		"gates":
			var cx := randf_range(250.0, 470.0)
			for i in 4:
				var g := _ent("gate", cx, y0 + i * 210.0)
				g["w"] = 200.0 - diff * 50.0
				g["done"] = false
				g["hit"] = false
				cx = clampf(cx + randf_range(-130.0, 130.0), 200.0, 520.0)
		"boost":
			var b := _ent("boost", randf_range(140.0, 580.0), y0)
			b["done"] = false
		"bare":
			var e5 := _ent("bare", randf_range(180.0, 540.0), y0)
			e5["rx"] = randf_range(150.0, 230.0)
			e5["ry"] = randf_range(100.0, 150.0)
		"ice":
			var e6 := _ent("ice", randf_range(180.0, 540.0), y0)
			e6["rx"] = randf_range(170.0, 250.0)
			e6["ry"] = randf_range(110.0, 170.0)
		"drift":
			var e7 := _ent("drift", randf_range(180.0, 540.0), y0)
			e7["rx"] = randf_range(110.0, 170.0)
			e7["ry"] = randf_range(80.0, 120.0)
		"cabin":
			var left := randf() < 0.5
			_ent("cabin", randf_range(90.0, 150.0) if left else randf_range(570.0, 630.0), y0)
			for i in 2:
				var x2 := randf_range(FIELD_L + 10.0, FIELD_R - 10.0)
				if absf(x2 - safe) > gap * 0.5:
					_ent("pine", x2, y0 + randf_range(-80.0, 80.0))

# ---------- loop ----------
func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 40.0)
	var vs := get_viewport().get_visible_rect().size
	camera.offset = Vector2(0, -maxf(0.0, (vs.y - H) * 0.5)) + (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake if _shake > 0.05 else Vector2.ZERO)
	if state == "run":
		var kd := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kd -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kd += 1.0
		# keys felt about a quarter twitchier than a finger, so they pull on a shorter lead
		if kd != 0.0:
			target_x = clampf(bx + kd * 190.0, FIELD_L, FIELD_R)
		_step(minf(delta, 0.05))
	elif state == "title":
		demo = true
		_shake = 0.0
		target_x = lerpf(target_x, _pilot_x(), minf(1.0, delta * 3.0))
		_step(minf(delta, 0.05))
		demo = false
		if dist > 6500.0 and not _fading:
			_go_title()
	elif state == "countdown":
		t_run += delta
		count_t -= delta
		if count_t <= 0.0:
			_start()
			_pop("GO!", Vector2(bx, dist - 140.0), true)
	else:
		t_run += delta
	sfx.hush = state == "title"
	spray.position = Vector2(0, r * 0.75)
	spray.emitting = (state == "run" or state == "title") and air <= 0.0 and sp > 160.0
	spray.speed_scale = 1.0 + sp / 700.0
	spray.scale_amount_min = 0.08 + r / 500.0
	spray.scale_amount_max = 0.22 + r / 260.0
	if falling:
		fall_t += delta
	field.position.y = BALL_SY - dist
	slope_mat.set_shader_parameter("scroll", dist - BALL_SY)
	ball_node.position = Vector2(bx, dist)
	if state == "run" or state == "title":
		_q_t += delta
		_q_acc += delta
		_q_n += 1
		_run_clock += delta
		if _q_t >= 3.0:
			var avg := _q_acc / maxf(1.0, float(_q_n))
			if hq and (avg > 0.021 or quality > 0):
				_set_hq(false)   # the smoothing is costing frames: back off BEFORE the effects tiers start dropping
				analytics.track("hq_off", {"fps": int(1.0 / avg)})
			elif avg > 0.027 and quality < 2 and _run_clock > 6.0:
				quality += 1
				_apply_quality()
				analytics.track("quality_drop", {"level": quality, "fps": int(1.0 / avg)})
			if state == "run" and not _perf_sent and _run_clock > 20.0:
				_perf_sent = true
				analytics.track("perf_sample", {"fps": int(1.0 / avg), "quality": quality})
			_q_t = 0.0
			_q_acc = 0.0
			_q_n = 0
	_land_t -= delta
	if _land_t <= 0.0:
		_land_t = 0.5
		landscape_touch = _is_phone_web() and bool(JavaScriptBridge.eval("window.innerWidth > window.innerHeight * 1.15 && !document.fullscreenElement"))
	field.queue_redraw()
	ball_node.queue_redraw()
	hud.set_stats({"m": meters(), "bonus": bonus, "best": best, "r": r, "r_cap": R_CAP, "stuck": stuck_t / STUCK_MAX, "combo": combo, "wind": wind * gust,
		"state": state, "frac": clampf(dist / FINISH_Y, 0.0, 1.0), "best_frac": clampf(best_m * 20.0 / FINISH_Y, 0.0, 1.0), "gap": av_gap, "sp": sp, "boost": boost_t, "best_m": best_m, "count": count_t, "runs": runs, "eaten": total_eaten, "land": landscape_touch})

func _step(dt: float) -> void:
	t_run += dt
	var dm := dist / 20.0
	gust = 0.85 + 0.55 * sin(t_run * 0.7) * sin(t_run * 0.31 + 1.0) + 0.3 * sin(t_run * 1.9)
	wind = 0.55 * sin(dm * 0.0035) * smoothstep(100.0, 700.0, dm)
	boost_t = maxf(0.0, boost_t - dt)
	var on_ice := false
	var on_bare := false
	var in_drift := false
	for e in ents:
		var k: String = e.k
		if k == "ice" or k == "bare" or k == "drift":
			var ex: float = (bx - e.x) / e.rx
			var ey: float = (dist - e.y) / e.ry
			if ex * ex + ey * ey < 1.0:
				if k == "ice":
					on_ice = true
				elif k == "bare":
					on_bare = true
				else:
					in_drift = true
	if air > 0.0:
		on_ice = false
		on_bare = false
		in_drift = false
	# speed: the slope pulls you down, a bigger ball runs faster, ice is quick, bare ground drags
	var vmax := minf(500.0 + minf(dm, 2500.0) * 0.22 + r * 2.2 + (90.0 if on_ice else 0.0) + (400.0 if boost_t > 0.0 else 0.0), 1350.0)
	var acc := 330.0 + (200.0 if on_ice else 0.0) + (700.0 if boost_t > 0.0 else 0.0)
	if on_bare:
		vmax *= 0.7
		r = maxf(8.0, r - 3.2 * dt)
	sp = move_toward(sp, vmax, acc * dt) if sp < vmax else move_toward(sp, vmax, 140.0 * dt)
	stat_top = maxf(stat_top, sp)
	# steering: a heavy ball answers slowly, ice hardly answers at all
	var k_steer := 56.0 / (1.0 + r / 60.0)
	var damp := 2.4 if on_ice else 9.0
	bvx += ((target_x - bx) * k_steer - bvx * damp) * dt
	bvx += wind * gust * 160.0 / (1.0 + r / 45.0) * dt
	bx += bvx * dt
	if bx < FIELD_L + r * 0.4:
		bx = FIELD_L + r * 0.4
		bvx = absf(bvx) * 0.35
	elif bx > FIELD_R - r * 0.4:
		bx = FIELD_R - r * 0.4
		bvx = -absf(bvx) * 0.35
	dist += sp * dt
	roll += sp * dt / maxf(r, 1.0)
	# it grows while it rolls on snow
	if air <= 0.0 and not on_ice and not on_bare:
		var g := (0.7 + sp / 600.0) * (1.0 - r / (R_CAP + 6.0)) * (3.0 if in_drift else 1.0)
		r = minf(R_CAP, r + g * dt)
		if in_drift and randf() < 0.3:
			Fx.puff(field, Vector2(bx, dist + r * 0.6), Color(1, 1, 1, 0.9), 2, 90.0, 0.7)
	elif air > 0.0:
		air -= dt
		if air <= 0.0:
			air = 0.0
			Fx.puff(field, Vector2(bx, dist), Color(0.96, 0.98, 1.0), 16, 340.0, 1.4, 180.0, Vector2(0, -1), 0.7)
			sfx.play("thud", -4.0, 0.8)
			_shake = maxf(_shake, 9.0)
			r = minf(R_CAP, r + 2.0)
	stat_biggest = maxf(stat_biggest, r)
	if demo:
		r = 56.0
		stuck_t = 0.0
	crash_cd = maxf(0.0, crash_cd - dt)
	pulse = maxf(0.0, pulse - dt * 5.0)
	_scream_cd = maxf(0.0, _scream_cd - dt)
	for a in absorbs:
		a.at += dt
	absorbs = absorbs.filter(func(a): return a.at < 0.32)
	combo_t = maxf(0.0, combo_t - dt)
	if combo_t <= 0.0:
		combo = 0
	# things move
	for e in ents:
		var ek: String = e.k
		if ek == "hiker" or ek == "skier":
			# people run from the ball
			var fdx: float = e.x - bx
			var fdy: float = e.y - dist
			var near: bool = fdy > -140.0 and fdy < 640.0 and absf(fdx) < 480.0
			e["panic"] = near
			if near:
				# run away from the ball, but never into a wall: near an edge, slip downhill past it instead
				var dir: float = signf(fdx) if absf(fdx) > 14.0 else (1.0 if e.seed > 5.0 else -1.0)
				var spd: float = 300.0 if ek == "hiker" else 360.0
				var into_wall: float = 0.0
				if e.x < 240.0 and dir < 0.0:
					into_wall = clampf((240.0 - e.x) / 130.0, 0.0, 1.0)
				elif e.x > W - 240.0 and dir > 0.0:
					into_wall = clampf((e.x - (W - 240.0)) / 130.0, 0.0, 1.0)
				var side_v: float = dir * spd * (1.0 - 1.0 * into_wall)
				var wall_prox: float = clampf((150.0 - minf(e.x, W - e.x)) / 150.0, 0.0, 1.0)
				side_v += (1.0 if e.x < W * 0.5 else -1.0) * 230.0 * wall_prox          # the walls push them back toward the middle
				side_v += sin(t_run * 5.0 + e.seed * 3.0) * 70.0                  # a panicked weave, so they do not run in lines
				var down_v: float = (190.0 if ek == "hiker" else 310.0) + 260.0 * into_wall
				e.vx = lerpf(e.vx, side_v, minf(1.0, dt * 6.0))
				e.vy = lerpf(e.vy, down_v, minf(1.0, dt * 3.0))
				if e.x < 60.0:
					e.vx = maxf(e.vx, 60.0)
				elif e.x > W - 60.0:
					e.vx = minf(e.vx, -60.0)
				# and keep apart from each other
				for o in ents:
					if o != e and (o.k == "hiker" or o.k == "skier") and absf(o.y - e.y) < 60.0 and absf(o.x - e.x) < 60.0:
						var push: float = signf(e.x - o.x) if absf(e.x - o.x) > 1.0 else (1.0 if e.seed > o.get("seed", 0.0) else -1.0)
						e.vx += push * 360.0 * dt * 6.0
			elif ek == "skier":
				e.vx = sin(t_run * 1.6 + e.seed) * 110.0
		if e.get("vx", 0.0) != 0.0 or e.get("vy", 0.0) != 0.0:
			e.x += e.vx * dt
			e.y += e.vy * dt
		e.t = e.get("t", 0.0) + dt * (2.4 if e.get("panic", false) else 1.0)
	# gates and pads
	for e in ents:
		var kk: String = e.k
		if kk == "gate" and not e.done and dist >= e.y:
			e.done = true
			e.hit = absf(bx - e.x) < e.w * 0.5
			if e.hit:
				combo += 1
				combo_t = 1.8
				var gp := 25 * combo
				bonus += gp
				sp = minf(1350.0, sp + 70.0)
				stat_gates += 1
				_event("gate")
				_pop("+%d" % gp, Vector2(e.x, e.y - 90.0))
			else:
				combo = 0
		elif kk == "boost" and not e.done and absf(bx - e.x) < 52.0 and absf(dist - e.y) < 40.0 and air <= 0.0:
			e.done = true
			boost_t = 2.4
			sp = minf(1350.0, sp + 300.0)
			_pop("BOOST!", Vector2(e.x, e.y - 70.0), true)
			sfx.play("whoosh", -12.0, 1.4)
			_shake = maxf(_shake, 6.0)
	# collisions
	wedged = false
	if air <= 0.0:
		for e in ents:
			if e.get("gone", false):
				continue
			var k3: String = e.k
			if not KIND.has(k3) and k3 != "ramp":
				continue
			if e.y < dist - 200.0 or e.y > dist + 200.0:
				continue
			var er: float = e.get("er", 10.0)
			var dv := Vector2(bx - e.x, dist - e.y)
			var rr := r * 0.9 + er
			if dv.length_squared() < rr * rr:
				if k3 == "ramp":
					air = air_dur
					sp = minf(1350.0, sp + 200.0)
					e.gone = true
					stat_ramps += 1
					_event("ramp")
					sfx.play("whoosh", -12.0, 1.3)
					continue
				_touch(e, dv)
	if air <= 0.0 and state == "run":
		for e in ents:
			if e.k == "cliff" and dist > e.y + 20.0 and dist < e.y + e.h - 20.0 and absf(bx - e.x) > e.w * 0.5 - r * 0.2:
				_fall()
				break
	# wedged: pinned against something bigger than you. A ring fills; steer round it to get free.
	if wedged:
		stuck_t = minf(STUCK_MAX, stuck_t + dt)
	else:
		stuck_t = maxf(0.0, stuck_t - dt * 2.5)
	if stuck_t >= STUCK_MAX:
		_over("Wedged!")
	elif r < 10.0:
		_over("Melted away")
	# the avalanche
	var av_v := clampf(430.0 + dm * 0.22, 430.0, 1050.0)
	if dist - av_y > 1300.0:
		av_v *= 1.35
	av_y += (200.0 if t_run < 5.0 else av_v) * dt
	av_gap = dist - av_y
	if demo:
		av_y = dist - 5000.0
		av_gap = 9999.0
	if av_gap < 70.0 + r * 0.4 and state == "run":
		_over("Buried!")
	# the finish
	if dist >= FINISH_Y and state == "run":
		won = true
		bonus += 1500 + int(maxf(0.0, 240.0 - t_run) * 6.0)
		_over("You made it!")
	# trail, cleanup, generation, biome
	if trail.is_empty() or Vector2(bx, dist).distance_to(trail[trail.size() - 1]) > 14.0:
		trail.append(Vector2(bx, dist))
		if trail.size() > 80:
			trail.pop_front()
	_gen_until(dist + 1900.0)
	var keep: Array = []
	for e in ents:
		if e.y > dist - 500.0 and not e.get("gone", false) and e.y < dist + 3200.0 and e.x > -120.0 and e.x < W + 120.0:
			keep.append(e)
	ents = keep
	_biome_t -= dt
	if _biome_t <= 0.0:
		_biome_t = 0.4
		_apply_biome(2300.0 if demo else dm)
	var mood := int(clampf((r - R0) / (R_CAP - R0) * 4.0, 0.0, 4.0))
	if av_gap < 650.0:
		mood = 4
	if mood != _last_mood:
		_last_mood = mood
		music.set_mood(mood)

func _fall() -> void:
	falling = true
	fall_t = 0.0
	_event("crash")
	sfx.play("fall", -10.0, 1.0)
	_over("Fell off a cliff!")

func _group(k: String) -> String:
	match k:
		"hiker": return "hikers"
		"skier": return "skiers"
		"gnome": return "gnomes"
		"sapling", "pine", "bigpine": return "trees"
		"rock", "boulder", "roller", "giant": return "rocks"
		"cabin": return "cabins"
		"sled": return "sleds"
	return "other"

func _event(kind: String) -> void:

	if events.size() < 200:
		events.append({"f": clampf(dist / FINISH_Y, 0.0, 1.0), "k": kind})

func _touch(e: Dictionary, dv: Vector2) -> void:
	var k: String = e.k
	var s: float = e.s
	var eff := r * (1.35 if boost_t > 0.0 else 1.0)
	if eff >= s:
		# eaten or smashed
		e.gone = true
		absorbs.append({"k": k, "x": e.x, "y": e.y, "vx": e.get("vx", 0.0), "seed": e.get("seed", 0.0), "h": e.get("h", 60.0), "t": e.get("t", 0.0), "at": 0.0, "panic": true})
		pulse = 1.0
		if (k == "hiker" or k == "skier" or k == "gnome" or k == "sled") and _scream_cd <= 0.0:
			_scream_cd = 0.1
			sfx.play("scream", -9.0, 1.35 if k == "gnome" else (0.8 if k == "sled" else randf_range(0.9, 1.25)))
		var gain: float = e.gain
		r = minf(R_CAP, r + gain * 0.5)
		combo += 1
		combo_t = 1.8
		var pts := int(float(e.pts) * (1.0 + 0.25 * (combo - 1)))
		bonus += pts
		sp = sp * (0.97 if s < 30.0 else 0.9)
		if s == 0.0:
			stat_eaten += 1
		else:
			stat_smashed += 1
		var grp := _group(k)
		kills[grp] = int(kills.get(grp, 0)) + 1
		if k == "gnome":
			_event("gnome")
		elif s >= 50.0:
			_event("smash")
		var col := Color(0.96, 0.98, 1.0)
		if k == "pine" or k == "bigpine" or k == "sapling":
			col = Color(0.50, 0.78, 0.66)
		elif k == "rock" or k == "boulder" or k == "roller":
			col = Color(0.6, 0.63, 0.7)
		elif k == "cabin":
			col = Color(0.7, 0.5, 0.32)
		elif k == "sled":
			col = Color(0.9, 0.3, 0.3)
		Fx.puff(field, Vector2(e.x, e.y - 20.0), col, 10 + int(s / 6.0), 260.0 + s * 3.0, 1.0 + s / 60.0)
		Fx.puff(field, Vector2(e.x, e.y - 20.0), Color(0.96, 0.98, 1.0), 8, 220.0, 0.9)
		if s >= 30.0:
			sfx.play("crunch", -4.0, 0.8 + 20.0 / (20.0 + s))
		_shake = maxf(_shake, 3.0 + s * 0.12)
		if s >= 30.0 or k == "gnome" or combo >= 3:
			_pop(("+%d" % pts) + ("  x%d" % combo if combo > 2 else ""), Vector2(e.x, e.y - 60.0), k == "gnome")
	else:
		# too big for you: you stop dead against it, exactly at its edge
		var n := dv.normalized() if dv.length() > 0.01 else Vector2(0, -1)
		var er: float = e.er
		var need := r * 0.9 + er
		bx = e.x + n.x * need
		dist = e.y + n.y * need
		bvx *= 0.2
		sp = 0.0
		wedged = true
		if crash_cd <= 0.0 and stuck_t < 0.1:
			crash_cd = 0.8
			r *= 0.96
			combo = 0
			_event("crash")
			_shake = maxf(_shake, 14.0)
			sfx.play("thud", -4.0, 0.9)
			Fx.puff(field, Vector2(bx, dist - r * 0.5), Color(0.96, 0.98, 1.0), 12, 280.0, 1.1)

func _over(reason: String) -> void:
	if state != "run":
		return
	state = "over"
	portal.gameplay_stop()
	over_reason = reason
	_shake = 16.0
	Fx.puff(field, Vector2(bx, dist), Color(0.96, 0.98, 1.0), 26, 420.0, 1.6)
	runs += 1
	total_eaten += stat_eaten
	var sc := score()
	var is_best := sc > best
	if is_best:
		best = sc
	var prev_best_m := best_m
	if meters() > best_m:
		best_m = meters()
	_save()
	analytics.track("run_end", {"reason": reason, "meters": meters(), "score": sc, "seconds": int(t_run), "eaten": stat_eaten, "smashed": stat_smashed, "biggest": int(stat_biggest), "new_best": is_best})
	var info := {"reason": reason, "won": won, "m": meters(), "bonus": bonus, "score": sc, "best": best, "is_best": is_best, "r": stat_biggest,
		"frac": clampf(dist / FINISH_Y, 0.0, 1.0), "best_frac": clampf(prev_best_m * 20.0 / FINISH_Y, 0.0, 1.0), "events": events.duplicate(),
		"eaten": stat_eaten, "kills": kills.duplicate(), "smashed": stat_smashed, "gates": stat_gates, "ramps": stat_ramps, "top": int(stat_top / 20.0 * 3.6), "time": int(t_run), "total_m": MOUNTAIN_M}
	get_tree().create_timer(0.9).timeout.connect(func(): hud.show_over(info))

func _pop(text: String, at: Vector2, gold: bool = false) -> void:
	if demo:
		return
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 40 if gold else 34)
	l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.3) if gold else Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.18, 0.4))
	l.add_theme_constant_override("outline_size", 8)
	l.position = at - Vector2(60, 20)
	l.z_index = 60
	field.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 90.0, 0.9).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.tween_callback(l.queue_free)

func _apply_biome(dm: float) -> void:
	var night := smoothstep(1200.0, 2200.0, dm)
	var dusk := smoothstep(400.0, 1200.0, dm) * (1.0 - night)
	var day_l := Color(0.92, 0.95, 1.0)
	var day_s := Color(0.62, 0.72, 0.90)
	var dusk_l := Color(0.94, 0.86, 0.95)
	var dusk_s := Color(0.56, 0.54, 0.78)
	var nl := Color(0.58, 0.68, 0.92)
	var ns := Color(0.22, 0.30, 0.55)
	slope_mat.set_shader_parameter("lit", day_l.lerp(dusk_l, dusk).lerp(nl, night))
	slope_mat.set_shader_parameter("shade", day_s.lerp(dusk_s, dusk).lerp(ns, night))
	slope_mat.set_shader_parameter("forest", Color(0.18, 0.28, 0.32).lerp(Color(0.05, 0.10, 0.18), night))
	slope_mat.set_shader_parameter("night", night)
	var amount := 0.55 + 0.45 * smoothstep(0.0, 3000.0, dm)
	var bliz := 0.8 * smoothstep(2400.0, 3600.0, dm)
	var tone := Color(0.96, 0.98, 1.0).lerp(Color(0.70, 0.78, 0.95), night)
	for pair in [[snow_back, 0.65, 2.0], [snow_front, 1.0, 3.2]]:
		var m: ShaderMaterial = pair[0].material
		m.set_shader_parameter("amount", amount)
		m.set_shader_parameter("blizzard", bliz)
		m.set_shader_parameter("pace", 0.35)
		m.set_shader_parameter("wind", clampf(wind * gust, -1.0, 1.0))
		m.set_shader_parameter("tone", tone)
		m.set_shader_parameter("haze_tone", Color(0.86, 0.90, 0.96).lerp(Color(0.30, 0.38, 0.58), night))
		m.set_shader_parameter("alpha_scale", pair[1])
		m.set_shader_parameter("speed", pair[2])
	var vm := vig.material as ShaderMaterial
	vm.set_shader_parameter("tint", Color(0.20, 0.26, 0.40).lerp(Color(0.02, 0.04, 0.12), night))
	vm.set_shader_parameter("strength", 0.25 + 0.3 * night + (0.2 if av_gap < 600.0 else 0.0))

# ---------- drawing ----------
func _draw_field() -> void:
	var y_lo := dist - BALL_SY - 160.0
	var y_hi := dist + (H - BALL_SY) + 260.0
	var night := float(slope_mat.get_shader_parameter("night"))
	if trail.size() > 1:
		field.draw_polyline(PackedVector2Array(trail), Color(0.50, 0.62, 0.86, 0.34), maxf(6.0, r * 1.3), true)
	var vis: Array = []
	for e in ents:
		if e.y > y_lo - 300.0 and e.y < y_hi:
			if quality >= 2 and (e.k == "edge" or e.k == "bank") and int(float(e.y) / 7.0) % 2 == 0:
				continue
			vis.append(e)
	for e in vis:
		var k: String = e.k
		if k == "ice" or k == "bare" or k == "drift":
			Art.patch(field, k, Vector2(e.x, e.y), e.rx, e.ry, e.seed)
		elif k == "boost":
			Art.boost(field, Vector2(e.x, e.y), e.done, t_run)
		elif k == "gate":
			Art.gate(field, Vector2(e.x, e.y), e.w, e.done, e.hit, t_run)
		elif k == "bank":
			_bank(Vector2(e.x, e.y), float(e.w), night)
		elif k == "cliff":
			Art.cliff(field, e.y, e.h, e.x, e.w, t_run)
	vis.sort_custom(func(a, b): return a.y < b.y)
	for e in vis:
		_draw_kind(String(e.k), Vector2(e.x, e.y), e, night)
	# a red ring and a warning sign on anything that would stop you dead (they vanish as you grow big enough to smash them)
	var eff := r * (1.35 if boost_t > 0.0 else 1.0)
	for e in vis:
		var kd: String = e.k
		if state != "title" and KIND.has(kd) and float(e.s) > eff and e.y > dist - 60.0 and e.y < dist + 560.0 and absf(float(e.x) - bx) < r * 0.9 + float(e.er) + 150.0:
			Art.danger(field, Vector2(e.x, e.y), float(e.er), _kind_h(kd), t_run)
	# what you have just eaten is pulled into the ball
	for a in absorbs:
		var u: float = clampf(a.at / 0.3, 0.0, 1.0)
		var ez: float = u * u * (3.0 - 2.0 * u)
		var apos := Vector2(a.x, a.y).lerp(Vector2(bx, dist - 4.0), ez)
		var asc: float = lerpf(1.0, 0.12, ez)
		var person: bool = a.k == "hiker" or a.k == "skier" or a.k == "sled"
		if person:
			apos.y -= sin(PI * ez) * 70.0
		field.draw_set_transform(apos, ez * (5.5 if person else 2.4), Vector2(asc, asc))
		_draw_kind(String(a.k), Vector2.ZERO, a, night)
		field.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_avalanche(y_lo, y_hi)

func _jacket(e: Dictionary) -> Color:
	var jc := [Color(0.92, 0.5, 0.15), Color(0.2, 0.6, 0.9), Color(0.3, 0.7, 0.4), Color(0.85, 0.25, 0.3), Color(0.6, 0.4, 0.85), Color(0.95, 0.8, 0.2)]
	return jc[int(float(e.get("seed", 0.0)) * 7.0) % jc.size()]

func _kind_h(k: String) -> float:
	match k:
		"pine": return 92.0
		"bigpine": return 150.0
		"rock": return 34.0
		"boulder": return 58.0
		"giant": return 86.0
		"roller": return 46.0
		"cabin": return 110.0
		"sled": return 40.0
	return 40.0

func _draw_kind(k: String, p: Vector2, e: Dictionary, night: float) -> void:
	var panic: bool = e.get("panic", false)
	var vx: float = e.get("vx", 0.0)
	var tt: float = e.get("t", 0.0)
	match k:
		"edge": _tree(p, float(e.h), night)
		"sapling": _tree(p, 38.0, night)
		"pine": _tree(p, 92.0, night)
		"bigpine": _tree(p, 150.0, night)
		"rock": _rock(p, 30.0, e, night)
		"boulder": _rock(p, 52.0, e, night)
		"roller": _rock(p + Vector2(0, -sin(tt * 9.0) * 2.0), 40.0, e, night)
		"giant": _rock(p, 80.0, e, night)
		"cabin": Art.cabin(field, p, 66.0, tt)
		"hiker": Art.person(field, p, tt, _jacket(e), vx > 0.0, false, 1.0, panic)
		"skier": Art.person(field, p, tt, _jacket(e), vx > 0.0, true, SKIER_SCALE, panic)
		"sled": Art.sled(field, p, 32.0, vx > 0.0, tt)
		"gnome": Art.gnome_gold(field, p, tt)
		"ramp": Art.ramp(field, p, 84.0, t_run)
		"finish": Art.finish(field, p, tt)

func _draw_avalanche(y_lo: float, y_hi: float) -> void:
	var front := av_y
	if front < y_lo - 400.0 or state == "title" or state == "countdown":
		return
	var top := y_lo - 400.0
	var bot := minf(front, y_hi)
	field.draw_rect(Rect2(-80.0, top, W + 160.0, bot - top), Color(0.95, 0.97, 1.0, 0.96))
	var x := -50.0
	while x < W + 60.0:
		var wob := sin(t_run * 2.2 + x * 0.05) * 14.0
		var rr := 44.0 + 26.0 * absf(sin(x * 0.37 + 1.0))
		field.draw_circle(Vector2(x, front + wob + 14.0), rr, Color(0.74, 0.82, 0.96, 0.9))
		field.draw_circle(Vector2(x, front + wob), rr * 0.94, Color(0.97, 0.98, 1.0))
		field.draw_circle(Vector2(x + 14.0, front + wob - 18.0), rr * 0.5, Color(1, 1, 1))
		x += 36.0
	for k in 10:
		var px := fmod(k * 97.0 + t_run * 60.0, W + 100.0) - 20.0
		field.draw_circle(Vector2(px, front + 80.0 + sin(t_run * 3.0 + k) * 30.0 + 20.0 * k), 6.0 + (k % 3) * 2.0, Color(0.9, 0.94, 1.0, 0.6))
	field.draw_rect(Rect2(-80.0, front + 90.0, W + 160.0, 90.0), Color(0.45, 0.55, 0.8, 0.10))

func _draw_ball() -> void:
	var lift := 0.0
	if air > 0.0:
		lift = sin(PI * (1.0 - air / air_dur)) * 70.0
	var wob := Vector2.ZERO
	if stuck_t > 0.05:
		wob = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * (1.0 + 3.0 * stuck_t / STUCK_MAX)
	var c := Vector2(0, -lift) + wob
	var sh := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		sh.append(Vector2(cos(a) * r * (1.0 - lift / 260.0), sin(a) * r * 0.32 * (1.0 - lift / 260.0)) + Vector2(10, r * 0.55))
	ball_node.draw_colored_polygon(sh, Color(0.22, 0.30, 0.52, 0.35))
	var sc := 1.0 + lift / 220.0
	var rr := r * sc * (1.0 + 0.12 * pulse)
	if falling:
		c += Vector2(0, fall_t * 240.0)
		rr *= clampf(1.0 - fall_t * 1.4, 0.05, 1.0)
	if boost_t > 0.0:
		ball_node.draw_circle(c, rr * 1.35, Color(1.0, 0.85, 0.3, 0.22 + 0.1 * sin(t_run * 20.0)))
	ball_node.draw_circle(c, rr, Color(0.66, 0.76, 0.92))
	ball_node.draw_circle(c + Vector2(-rr * 0.08, -rr * 0.10), rr * 0.92, Color(0.88, 0.93, 1.0))
	ball_node.draw_circle(c + Vector2(-rr * 0.22, -rr * 0.26), rr * 0.58, Color(0.99, 1.0, 1.0))
	for k in 7:
		var a := roll * 1.0 + k * 0.9
		var ofs := Vector2(cos(a), sin(a) * 0.5) * rr * (0.15 + 0.6 * float(k % 3) / 3.0)
		ball_node.draw_circle(c + ofs, maxf(2.0, rr * 0.08), Color(0.62, 0.72, 0.9, 0.7))
	# a face: he is Snow Mercy. The eyes follow where he steers; the mouth changes with what is happening to him.
	if rr > 14.0:
		var lookx := clampf(bvx / 400.0, -1.0, 1.0)
		var scared := stuck_t > 0.3 or falling
		var wow := air > 0.0 or boost_t > 0.0 or pulse > 0.4
		var ey := -rr * 0.10
		var ink := Color(0.2, 0.28, 0.5)
		for sx: float in [-1.0, 1.0]:
			var ec := c + Vector2(sx * rr * 0.30, ey)
			ball_node.draw_circle(ec, rr * (0.23 if (scared or wow) else 0.19), Color(1, 1, 1))
			ball_node.draw_circle(ec + Vector2(lookx * rr * 0.07, rr * 0.03), rr * 0.09, Color(0.1, 0.12, 0.22))
			var by := ey - rr * 0.28
			var inner := c + Vector2(sx * rr * 0.30 - sx * rr * 0.17, by + (0.0 if scared else rr * 0.07))
			var outer := c + Vector2(sx * rr * 0.30 + sx * rr * 0.17, by - (rr * 0.06 if scared else 0.0))
			ball_node.draw_line(inner, outer, ink, maxf(2.0, rr * 0.06), true)
		var mc := c + Vector2(0, rr * 0.30)
		if scared:
			ball_node.draw_line(mc + Vector2(-rr * 0.2, 0), mc + Vector2(rr * 0.2, 0), ink, maxf(2.0, rr * 0.07))
		elif wow:
			ball_node.draw_circle(mc, rr * 0.13, ink)
		else:
			ball_node.draw_arc(mc + Vector2(0, -rr * 0.10), rr * 0.26, 0.35, PI - 0.35, 14, ink, maxf(2.5, rr * 0.08), true)
	ball_node.draw_arc(c, rr, 0, TAU, 40, Color(0.40, 0.54, 0.80), 3.0, true)
	# the wedge ring: it fills while you are pinned. Steer sideways round whatever has you.
	if stuck_t > 0.05:
		var f := stuck_t / STUCK_MAX
		var col := Color(1.0, 0.85, 0.3).lerp(Color(1.0, 0.25, 0.2), f)
		ball_node.draw_arc(c, rr + 16.0, -PI * 0.5, -PI * 0.5 + TAU * f, 48, col, 8.0, true)
		ball_node.draw_arc(c, rr + 16.0, 0.0, TAU, 48, Color(0, 0, 0, 0.25), 3.0, true)
		ball_node.draw_string(font, c + Vector2(-70, -rr - 30.0), "WEDGED", HORIZONTAL_ALIGNMENT_CENTER, 140.0, 30, col)
