extends Node
# Lightweight, anonymous event tracking: no names, no accounts, nothing personal. In a browser it sends events to Google Analytics 4 as soon as
# GA_ID is filled in (create a free GA4 property, copy its Measurement ID, which looks like G-XXXXXXXXXX). Until then it only keeps a local log,
# so the game works the same either way. Events are the questions that matter for a game like this:
#   session_start    returning (bool), days_since (days since the last visit), phone (bool)
#   run_start        run_no
#   run_end          reason, meters, score, seconds, eaten, smashed, biggest, new_best
#   share_click      score
#   fullscreen       (the player used a fullscreen button, or the first ROLL on a phone)
#   pause, quit_to_menu
#   quality_drop     level, fps        (the game found this device slow and turned effects down: tells us which devices struggle)
#   perf_sample      fps, quality      (average frame rate 20 s into a run)
const GA_ID := ""

var log: Array = []
var _ready_js := false

func _ready() -> void:
	# on a game portal (the CrazyGames SDK is present) there is no Google Analytics: their dashboard and ByteBrew cover it, and external scripts count against load time
	if get_node_or_null("/root/CrazyGames") != null:
		return
	if OS.has_feature("web") and GA_ID != "":
		var js := "(function(){var s=document.createElement('script');s.async=true;s.src='https://www.googletagmanager.com/gtag/js?id=%s';document.head.appendChild(s);window.dataLayer=window.dataLayer||[];window.gtag=function(){dataLayer.push(arguments)};gtag('js',new Date());gtag('config','%s',{anonymize_ip:true});})()" % [GA_ID, GA_ID]
		JavaScriptBridge.eval(js)
		_ready_js = true

func track(event_name: String, params: Dictionary = {}) -> void:
	log.append({"e": event_name, "p": params, "t": Time.get_unix_time_from_system()})
	if log.size() > 200:
		log.pop_front()
	if _ready_js:
		JavaScriptBridge.eval("if(window.gtag){gtag('event','%s',%s);}" % [event_name, JSON.stringify(params)])
