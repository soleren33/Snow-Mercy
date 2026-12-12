extends Node

const version = "1.0.1"
var godot_version = Engine.get_version_info().string
var is_initialised: bool = false
var has_adblock: bool = false

var Game: GameModule = GameModule.new()
var User: UserModule = UserModule.new()
var Data: DataModule = DataModule.new()
var Ad: AdModule = AdModule.new()

func _ready():
	# LOCAL CHANGE (Snow Mercy): the SDK only starts in the build exported with the custom feature tag "crazygames" (the CrazyGames export preset).
	# The itch.io build and desktop runs carry the same addon files but never load the SDK script or make any request.
	if not OS.has_feature("web") or not OS.has_feature("crazygames"):
		is_initialised = true
		return
	call_deferred("_init_sdk")


func _init_sdk() -> void:
	CrazyGamesBridge.callbacks.sdk_initialized.connect(self._on_sdk_initialized)
	CrazyGamesBridge.init_sdk(version)
	has_adblock = await CrazyGamesBridge.callbacks.adblock_detection_result


func _on_sdk_initialized():
	is_initialised = true;
	
	
func is_initialised_async():
	while (is_initialised == false):
		await get_tree().process_frame
